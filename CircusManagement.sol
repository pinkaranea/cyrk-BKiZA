//SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract CircusManagement{
    enum Specialization {
        Acrobat,
        Clown,
        Magician,
        Juggler
    }
    struct Circus {
        uint256 id;
        string name;
        address owner;
        uint256 reputation;
        uint256[] artistIds;
    }

    struct Artist {
        uint256 id;
        uint256 circusId;
        string name;
        Specialization specialization;
        uint8 skill;
        uint8 energy;
        uint256 successfulPerformances;
        uint256 failedPerformances;
    }

    // Liczniki utworzonych cyrków i artystów
    uint256 internal circusCount = 0;
    uint256 internal artistCount = 0;
    uint8 internal constant INITIAL_SKILL=20;
    uint8 internal constant INITIAL_ENERGY=100;
    
    uint8 internal constant TRAINING_COST=10;
    uint8 internal constant TRAINING_GAIN=5;

    uint8 internal constant MAX_SKILL=100;
    uint8 internal constant MAX_ENERGY=100;
    
    uint8 internal constant REST_GAIN=20;

    // Maksymalna dlugosc nazwy w bajtach
    uint256 internal constant MAX_NAME_LENGTH = 64;

    // Zdarzenie informujace o zatrudnieniu artysty
    event ArtistHired(
        uint256 indexed artistId,
        uint256 indexed circusId,
        string name,
        Specialization specialization
    );

    event ArtistTrained(
        uint256 indexed artistId,
        uint8 oldSkill,
        uint8 newSkill,
        uint8 oldEnergy,
        uint8 newEnergy

    );

    // Zdarzenie informujace o odpoczynku artysty
    event ArtistRested(
        uint256 indexed artistId,
        uint8 oldEnergy,
        uint8 newEnergy
    );


    // Zdarzenie informujące o utworzeniu cyrku
    event CircusCreated(
        uint256 indexed circusId,
        address indexed owner,
        string name
    );


// Sprawdzenie, czy uzytkownik jest wlascicielem artysty
modifier onlyArtistOwner(uint256 _artistId) {

    require(
        artists[_artistId].id != 0,
        "Artist does not exist"
    );

    require(
        circuses[artists[_artistId].circusId].owner == msg.sender,
        "You are not the artist owner"
    );

    _;
}


// Sprawdzanie poprawnosci nazwy
function _validateName(
    string calldata _name,
    string memory _emptyMessage
) internal pure {

    bytes memory nameBytes = bytes(_name);

    require(
        nameBytes.length > 0,
        _emptyMessage
    );

    require(
        nameBytes.length <= MAX_NAME_LENGTH,
        "Name is too long"
    );

    bool hasVisibleCharacter = false;

    for (uint256 i = 0; i < nameBytes.length; i++) {

        uint8 character = uint8(nameBytes[i]);

        require(
            character >= 32 && character != 127,
            "Name contains control characters"
        );

        if (character != 32) {
            hasVisibleCharacter = true;
        }
    }

    require(
        hasVisibleCharacter,
        _emptyMessage
    );
}

// Tworzenie nowego cyrku
    function createCircus(string calldata _name) external {

    require(
        circusIdByOwner[msg.sender] == 0,
        "You already own a circus"
    );

   _validateName(_name, "Circus name cannot be empty");

    circusCount++;

    Circus storage newCircus = circuses[circusCount];

    newCircus.id = circusCount;
    newCircus.name = _name;
    newCircus.owner = msg.sender;
    newCircus.reputation = 0;

    circusIdByOwner[msg.sender] = circusCount;

    emit CircusCreated(
        circusCount,
        msg.sender,
        _name
    );
    }


// Pobieranie ID cyrku na podstawie adresu wlasciciela
function getCircusIdByOwner(address _owner)
    external
    view //funkcja może odczytywać stan kontraktu, ale nie może go modyfikować
    returns (uint256) // określamy typ zwracanej wartości
{
    return circusIdByOwner[_owner];
}

// Pobieranie danych cyrku
function getCircus(uint256 _circusId)
    external
    view
    returns (Circus memory) // zwracany kopię danych struktury cyrku
{
    require(
        circuses[_circusId].id != 0,
        "Circus does not exist"
    );

    return circuses[_circusId];
}

    // Przechowywanie cyrków według ID
    mapping(uint256 => Circus) internal circuses;

    // Przechowywanie artystów według ID
    mapping(uint256 => Artist) internal artists;

    // Powiązanie adresu właściciela z ID cyrku
    mapping(address => uint256) internal circusIdByOwner;


// Zatrudnianie nowego artysty
function hireArtist(
    string calldata _name,
    Specialization _specialization
) external {

    uint256 circusId = circusIdByOwner[msg.sender];

    require(
        circusId != 0,
        "You must own a circus"
    );

    _validateName(_name, "Artist name cannot be empty");

    artistCount++;

    Artist storage newArtist = artists[artistCount];

    newArtist.id = artistCount;
    newArtist.circusId = circusId;
    newArtist.name = _name;
    newArtist.specialization = _specialization;
    newArtist.skill = INITIAL_SKILL;
    newArtist.energy = INITIAL_ENERGY;
    newArtist.successfulPerformances = 0;
    newArtist.failedPerformances = 0;

    circuses[circusId].artistIds.push(artistCount);

    emit ArtistHired(
        artistCount,
        circusId,
        _name,
        _specialization
    );
}

// Pobieranie danych konkretnego artysty
function getArtist(uint256 _artistId)
    external
    view
    returns (Artist memory)
{
    require(
        artists[_artistId].id != 0,
        "Artist does not exist"
    );

    return artists[_artistId];
}

// Pobieranie listy ID artystow danego cyrku
function getCircusArtists(uint256 _circusId)
    external
    view
    returns (uint256[] memory)
{
    require(
        circuses[_circusId].id != 0,
        "Circus does not exist"
    );

    return circuses[_circusId].artistIds;
}

// Pobieranie liczby wszystkich artystow
function getArtistCount()
    external
    view
    returns (uint256)
{
    return artistCount;
}


// Trening artysty
function trainArtist(uint256 _artistId)
    external
    onlyArtistOwner(_artistId)
{
    Artist storage artist = artists[_artistId];

    require(
        artist.energy >= TRAINING_COST,
        "Not enough energy"
    );

    require(
        artist.skill < MAX_SKILL,
        "Artist already has maximum skill"
    );

    uint8 oldSkill = artist.skill;
    uint8 oldEnergy = artist.energy;

    artist.energy -= TRAINING_COST;

    if (uint256(artist.skill) + TRAINING_GAIN > MAX_SKILL) {
        artist.skill = MAX_SKILL;
    } else {
        artist.skill += TRAINING_GAIN;
    }

    emit ArtistTrained(
        _artistId,
        oldSkill,
        artist.skill,
        oldEnergy,
        artist.energy
    );
}


// Odpoczynek artysty
function restArtist(uint256 _artistId)
    external
    onlyArtistOwner(_artistId)
{
    Artist storage artist = artists[_artistId];

    require(
        artist.energy < MAX_ENERGY,
        "Artist already has maximum energy"
    );

    uint8 oldEnergy = artist.energy;

    if (uint256(artist.energy) + REST_GAIN > MAX_ENERGY) {
        artist.energy = MAX_ENERGY;
    } else {
        artist.energy += REST_GAIN;
    }

    emit ArtistRested(
        _artistId,
        oldEnergy,
        artist.energy
    );
}

// Pobieranie liczby wszystkich cyrkow
function getCircusCount()
    external
    view
    returns (uint256)
{
    return circusCount;
}


// Pobieranie ID wlasnego cyrku
function getMyCircusId()
    external
    view
    returns (uint256)
{
    return circusIdByOwner[msg.sender];
}


// Pobieranie danych wlasnego cyrku
function getMyCircus()
    external
    view
    returns (Circus memory)
{
    uint256 circusId = circusIdByOwner[msg.sender];

    require(
        circusId != 0,
        "You must own a circus"
    );

    return circuses[circusId];
}


// Pobieranie liczby artystow danego cyrku
function getCircusArtistCount(uint256 _circusId)
    external
    view
    returns (uint256)
{
    require(
        circuses[_circusId].id != 0,
        "Circus does not exist"
    );

    return circuses[_circusId].artistIds.length;
}


}