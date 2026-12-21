#!/usr/bin/env python3
"""build_rbxlx.py: DriftMeet Rojo kaynaklarini dogrudan Roblox Studio'da acilabilen DriftMeet.rbxlx dosyasina derler."""

import os
import uuid
import xml.sax.saxutils as saxutils

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src")
OUT = os.path.join(ROOT, "DriftMeet.rbxlx")

def ref():
    return "RBX" + uuid.uuid4().hex[:16].upper()

def esc_cdata(text: str) -> str:
    return text.replace("]]>", "]]]]><![CDATA[>")

def read_text(path: str) -> str:
    with open(path, "r", encoding="utf-8") as f:
        return f.read()

def xml_module(name: str, source: str, indent: str = "\t\t\t") -> str:
    return (
        f'{indent}<Item class="ModuleScript" referent="{ref()}">\n'
        f'{indent}\t<Properties>\n'
        f'{indent}\t\t<string name="Name">{saxutils.escape(name)}</string>\n'
        f'{indent}\t\t<ProtectedString name="Source"><![CDATA[{esc_cdata(source)}]]></ProtectedString>\n'
        f'{indent}\t</Properties>\n'
        f'{indent}</Item>\n'
    )

def xml_script(class_name: str, name: str, source: str, children_xml: str, indent: str = "\t\t") -> str:
    return (
        f'{indent}<Item class="{class_name}" referent="{ref()}">\n'
        f'{indent}\t<Properties>\n'
        f'{indent}\t\t<string name="Name">{saxutils.escape(name)}</string>\n'
        f'{indent}\t\t<ProtectedString name="Source"><![CDATA[{esc_cdata(source)}]]></ProtectedString>\n'
        f'{indent}\t</Properties>\n'
        f'{children_xml}'
        f'{indent}</Item>\n'
    )

def collect_modules(folder_path: str, skip_file: str = ""):
    items = []
    for fn in sorted(os.listdir(folder_path)):
        if not fn.endswith(".luau") or fn == skip_file:
            continue
        mod_name = fn[:-5]
        items.append((mod_name, read_text(os.path.join(folder_path, fn))))
    return items

def main():
    shared_mods = collect_modules(os.path.join(SRC, "shared"))
    server_mods = collect_modules(os.path.join(SRC, "server"), skip_file="init.server.luau")
    client_mods = collect_modules(os.path.join(SRC, "client"), skip_file="init.client.luau")

    server_init = read_text(os.path.join(SRC, "server", "init.server.luau"))
    client_init = read_text(os.path.join(SRC, "client", "init.client.luau"))

    shared_xml = "".join(xml_module(n, s, "\t\t\t") for n, s in shared_mods)
    server_children = "".join(xml_module(n, s, "\t\t\t") for n, s in server_mods)
    client_children = "".join(xml_module(n, s, "\t\t\t\t") for n, s in client_mods)

    server_block = xml_script("Script", "Server", server_init, server_children, "\t\t")
    client_block = xml_script("LocalScript", "Client", client_init, client_children, "\t\t\t")

    xml = f'''<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
	<External>null</External>
	<External>nil</External>
	<Item class="Workspace" referent="{ref()}">
		<Properties>
			<string name="Name">Workspace</string>
			<float name="Gravity">196.2</float>
			<bool name="StreamingEnabled">true</bool>
			<int name="StreamingMinRadius">128</int>
			<int name="StreamingTargetRadius">512</int>
			<float name="FallenPartsDestroyHeight">-250</float>
		</Properties>
	</Item>
	<Item class="Lighting" referent="{ref()}">
		<Properties>
			<string name="Name">Lighting</string>
			<float name="Brightness">1.6</float>
			<float name="ClockTime">21.5</float>
			<Color3 name="Ambient"><R>0.12</R><G>0.14</G><B>0.24</B></Color3>
			<Color3 name="OutdoorAmbient"><R>0.18</R><G>0.22</G><B>0.36</B></Color3>
			<Color3 name="FogColor"><R>0.05</R><G>0.07</G><B>0.14</B></Color3>
			<float name="FogStart">140</float>
			<float name="FogEnd">680</float>
			<bool name="GlobalShadows">true</bool>
			<float name="EnvironmentDiffuseScale">0.65</float>
			<float name="EnvironmentSpecularScale">0.9</float>
		</Properties>
	</Item>
	<Item class="ReplicatedStorage" referent="{ref()}">
		<Properties>
			<string name="Name">ReplicatedStorage</string>
		</Properties>
		<Item class="Folder" referent="{ref()}">
			<Properties>
				<string name="Name">Shared</string>
			</Properties>
{shared_xml}\t\t</Item>
	</Item>
	<Item class="ServerScriptService" referent="{ref()}">
		<Properties>
			<string name="Name">ServerScriptService</string>
		</Properties>
{server_block}\t</Item>
	<Item class="StarterPlayer" referent="{ref()}">
		<Properties>
			<string name="Name">StarterPlayer</string>
			<float name="CharacterWalkSpeed">18</float>
		</Properties>
		<Item class="StarterPlayerScripts" referent="{ref()}">
			<Properties>
				<string name="Name">StarterPlayerScripts</string>
			</Properties>
{client_block}\t\t</Item>
	</Item>
	<Item class="TextChatService" referent="{ref()}">
		<Properties>
			<string name="Name">TextChatService</string>
			<token name="ChatVersion">1</token>
		</Properties>
	</Item>
</roblox>
'''

    with open(OUT, "w", encoding="utf-8") as f:
        f.write(xml)

    size_kb = os.path.getsize(OUT) / 1024
    print(f"OK: {OUT} olusturuldu ({size_kb:.1f} KB) | Shared={len(shared_mods)}, Server={len(server_mods)+1}, Client={len(client_mods)+1}")

if __name__ == "__main__":
    main()
