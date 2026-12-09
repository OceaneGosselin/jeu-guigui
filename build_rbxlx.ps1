# Builds WhiskerHaven.rbxlx directly from src/ Luau scripts (no Rojo required)
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$outPath = Join-Path $root 'WhiskerHaven.rbxlx'

function Read-LuauSource([string]$relPath) {
    $full = Join-Path $root $relPath
    if (-not (Test-Path $full)) {
        throw "Missing source file: $full"
    }
    $raw = [System.IO.File]::ReadAllText($full, [System.Text.Encoding]::UTF8)
    # Escape any accidental CDATA terminator
    return $raw.Replace(']]>', ']]]]><![CDATA[>')
}

$gameDataSrc = Read-LuauSource 'src\ReplicatedStorage\Shared\GameData.luau'
$shelterBuilderSrc = Read-LuauSource 'src\ServerScriptService\ShelterBuilder.server.luau'
$gameManagerSrc = Read-LuauSource 'src\ServerScriptService\GameManager.server.luau'
$datingClientSrc = Read-LuauSource 'src\StarterPlayer\StarterPlayerScripts\DatingClient.client.luau'
$feedbackSrc = Read-LuauSource 'src\StarterPlayer\StarterPlayerScripts\FeedbackEffects.client.luau'

$xml = @"
<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
	<External>null</External>
	<External>nil</External>
	<Item class="Workspace" referent="RBX0001">
		<Properties>
			<string name="Name">Workspace</string>
			<bool name="FilteringEnabled">true</bool>
		</Properties>
		<Item class="Part" referent="RBX0002">
			<Properties>
				<string name="Name">StarterFloor</string>
				<bool name="Anchored">true</bool>
				<Color3uint8 name="Color3uint8">4293709998</Color3uint8>
				<CoordinateFrame name="CFrame">
					<X>0</X>
					<Y>-1</Y>
					<Z>0</Z>
					<R00>1</R00><R01>0</R01><R02>0</R02>
					<R10>0</R10><R11>1</R11><R12>0</R12>
					<R20>0</R20><R21>0</R21><R22>1</R22>
				</CoordinateFrame>
				<Vector3 name="size">
					<X>40</X>
					<Y>2</Y>
					<Z>40</Z>
				</Vector3>
			</Properties>
		</Item>
		<Item class="Part" referent="RBX0003">
			<Properties>
				<string name="Name">WelcomeArch</string>
				<bool name="Anchored">true</bool>
				<Color3uint8 name="Color3uint8">4294565094</Color3uint8>
				<CoordinateFrame name="CFrame">
					<X>0</X>
					<Y>5</Y>
					<Z>-16</Z>
					<R00>1</R00><R01>0</R01><R02>0</R02>
					<R10>0</R10><R11>1</R11><R12>0</R12>
					<R20>0</R20><R21>0</R21><R22>1</R22>
				</CoordinateFrame>
				<Vector3 name="size">
					<X>14</X>
					<Y>2</Y>
					<Z>2</Z>
				</Vector3>
			</Properties>
		</Item>
		<Item class="SpawnLocation" referent="RBX0004">
			<Properties>
				<string name="Name">SpawnLocation</string>
				<bool name="Anchored">true</bool>
				<bool name="CanCollide">false</bool>
				<float name="Transparency">1</float>
				<CoordinateFrame name="CFrame">
					<X>0</X>
					<Y>0.5</Y>
					<Z>9</Z>
					<R00>1</R00><R01>0</R01><R02>0</R02>
					<R10>0</R10><R11>1</R11><R12>0</R12>
					<R20>0</R20><R21>0</R21><R22>1</R22>
				</CoordinateFrame>
				<Vector3 name="size">
					<X>6</X>
					<Y>1</Y>
					<Z>6</Z>
				</Vector3>
			</Properties>
		</Item>
	</Item>
	<Item class="SoundService" referent="RBX0010">
		<Properties>
			<string name="Name">SoundService</string>
		</Properties>
	</Item>
	<Item class="Lighting" referent="RBX0011">
		<Properties>
			<string name="Name">Lighting</string>
			<Color3 name="Ambient">
				<R>0.647058845</R>
				<G>0.572549045</G>
				<B>0.525490224</B>
			</Color3>
			<float name="Brightness">2.1</float>
			<float name="ClockTime">14.5</float>
			<Color3 name="OutdoorAmbient">
				<R>0.698039234</R>
				<G>0.635294139</G>
				<B>0.580392182</B>
			</Color3>
		</Properties>
	</Item>
	<Item class="ReplicatedStorage" referent="RBX0020">
		<Properties>
			<string name="Name">ReplicatedStorage</string>
		</Properties>
		<Item class="Folder" referent="RBX0021">
			<Properties>
				<string name="Name">Shared</string>
			</Properties>
			<Item class="ModuleScript" referent="RBX0022">
				<Properties>
					<string name="Name">GameData</string>
					<ProtectedString name="Source"><![CDATA[$gameDataSrc]]></ProtectedString>
				</Properties>
			</Item>
		</Item>
	</Item>
	<Item class="ServerScriptService" referent="RBX0030">
		<Properties>
			<string name="Name">ServerScriptService</string>
		</Properties>
		<Item class="Script" referent="RBX0031">
			<Properties>
				<string name="Name">ShelterBuilder</string>
				<ProtectedString name="Source"><![CDATA[$shelterBuilderSrc]]></ProtectedString>
			</Properties>
		</Item>
		<Item class="Script" referent="RBX0032">
			<Properties>
				<string name="Name">GameManager</string>
				<ProtectedString name="Source"><![CDATA[$gameManagerSrc]]></ProtectedString>
			</Properties>
		</Item>
	</Item>
	<Item class="StarterGui" referent="RBX0040">
		<Properties>
			<string name="Name">StarterGui</string>
		</Properties>
	</Item>
	<Item class="StarterPack" referent="RBX0041">
		<Properties>
			<string name="Name">StarterPack</string>
		</Properties>
	</Item>
	<Item class="StarterPlayer" referent="RBX0050">
		<Properties>
			<string name="Name">StarterPlayer</string>
		</Properties>
		<Item class="StarterPlayerScripts" referent="RBX0051">
			<Properties>
				<string name="Name">StarterPlayerScripts</string>
			</Properties>
			<Item class="LocalScript" referent="RBX0052">
				<Properties>
					<string name="Name">DatingClient</string>
					<ProtectedString name="Source"><![CDATA[$datingClientSrc]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX0053">
				<Properties>
					<string name="Name">FeedbackEffects</string>
					<ProtectedString name="Source"><![CDATA[$feedbackSrc]]></ProtectedString>
				</Properties>
			</Item>
		</Item>
	</Item>
</roblox>
"@

$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($outPath, $xml, $utf8NoBom)
$bytes = (Get-Item $outPath).Length
Write-Host "Successfully built WhiskerHaven.rbxlx ($bytes bytes)"
