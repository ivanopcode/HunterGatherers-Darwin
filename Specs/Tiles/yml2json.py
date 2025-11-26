"""
YAML to JSON Tile Converter

Setup and Usage:
    # Create virtual environment in Tiles directory
    python3 -m venv .venv
    
    # Activate virtual environment
    source .venv/bin/activate
    
    # Install dependencies
    pip install pyyaml
    
    # Run the script
    python3 yml2json.py
    
    # Deactivate when done
    deactivate

This script converts YAML tile definitions in the current directory
to a JSON database file (tile_db_new.json) in the parent directory.
"""

import os
import yaml
import json
import glob
import sys

# Configuration
ASSETS_DIR = "."  # Path to your .yaml files (current directory)
OUTPUT_FILE = "../tile_db_new.json"

# Mappings for Center-Slot Reduction Rule (Spec v1.7 §2.1)
# YAML Short Code -> JSON Edge Type
EDGE_MAP = {
    'G': 'GRASS',
    'F': 'FOREST',
    'R': 'RIVER',
    'S': 'RIVER' # System/Lake edges act as River for placement validation
}

def normalize_assets(asset_data):
    """Ensures all asset keys exist with default values."""
    if not asset_data:
        asset_data = {}
    
    return {
        "fish": asset_data.get("fish", 0),
        "animals": asset_data.get("animals", []),
        "mushrooms": asset_data.get("mushrooms", 0),
        "menhir": asset_data.get("menhir", False)
    }

def process_tile(yaml_data):
    """Converts a single YAML dict into the Engine JSON Schema."""
    
    # 1. Edge Reduction
    # Takes [L, C, R] and uses C to determine the edge type.
    edges_json = {}
    for direction in ['N', 'E', 'S', 'W']:
        slots = yaml_data['edges'][direction]
        center_slot = slots[1] # Index 1 is Center
        
        if center_slot not in EDGE_MAP:
            print(f"Error: Unknown slot code '{center_slot}' in tile {yaml_data['id']}")
            sys.exit(1)
            
        edges_json[direction] = EDGE_MAP[center_slot]

    # 2. Connections / Features
    connections_json = []
    for feature in yaml_data.get('features', []):
        conn_obj = {
            "id": feature['id'],
            "type": feature['type'],
            "connects": feature['connects'],
            "assets": normalize_assets(feature.get('assets'))
        }
        connections_json.append(conn_obj)

    # 3. Visual Anchors
    # YAML: List of flats -> JSON: Nested "features" list
    anchors_json = []
    if 'visual_anchors' in yaml_data:
        for anchor in yaml_data['visual_anchors']:
            anchors_json.append({
                "connection_id": anchor['id'],
                "type": "UNKNOWN", # Calculated or inferred, usually implicit in connection_id lookup
                "x": anchor['x'],
                "y": anchor['y']
            })
            
            # Helper: Inject type if we can map it from connections
            # (Optional quality of life improvement)
            matching_conn = next((c for c in connections_json if c['id'] == anchor['id']), None)
            if matching_conn:
                # Map RIVER_SEGMENT -> RIVER, GRASSLAND -> GRASS for the simplified anchor types
                full_type = matching_conn['type']
                simple_type = full_type.split('_')[0] 
                anchors_json[-1]['type'] = simple_type

    # 4. Construct Final Object
    tile_json = {
        "id": yaml_data['id'],
        "deck": yaml_data['deck'],
        "edges": edges_json,
        "connections": connections_json,
        "special": yaml_data.get("special", "NONE"),
        "visual_anchors": {
            "features": anchors_json
        }
    }

    # Persist flags such as has_lake for downstream logic.
    if 'has_lake' in yaml_data:
        tile_json['has_lake'] = bool(yaml_data['has_lake'])
    
    return tile_json

def main():
    print(f"🔍 Scanning {ASSETS_DIR} for definitions...")
    
    yaml_files = glob.glob(os.path.join(ASSETS_DIR, "*.yaml"))
    
    if not yaml_files:
        print("No YAML files found.")
        return

    tiles = []
    
    for filepath in yaml_files:
        try:
            with open(filepath, 'r') as f:
                data = yaml.safe_load(f)
                if not data: continue
                
                print(f"  Processing {data['id']}...")
                json_obj = process_tile(data)
                tiles.append(json_obj)
        except Exception as e:
            print(f"❌ Error processing {filepath}: {e}")
            sys.exit(1)

    # Sort tiles by ID for deterministic output
    tiles.sort(key=lambda x: x['id'])

    output_wrapper = {"tiles": tiles}

    print(f"💾 Writing {len(tiles)} tiles to {OUTPUT_FILE}...")
    
    # Ensure directory exists
    os.makedirs(os.path.dirname(OUTPUT_FILE), exist_ok=True)
    
    with open(OUTPUT_FILE, 'w') as f:
        json.dump(output_wrapper, f, indent=2)
        
    print("✅ Done.")

if __name__ == "__main__":
    main()
