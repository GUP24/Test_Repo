
DECLARE @intPersonsID as int
DECLARE @intFileLoadLogID as int

SET @intPersonsID = 0
SET @intFileLoadLogID = -1

--ArchiveDataOut834ST
DELETE FROM
ArchiveDataOut834ST
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834STHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END

--ArchiveDataOut834BGN
DELETE FROM
ArchiveDataOut834BGN
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834BGNHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END

--ArchiveDataOut834REF
DELETE FROM
ArchiveDataOut834REF
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834REFHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834DTP
DELETE FROM
ArchiveDataOut834DTP
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834DTPHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834N1
DELETE FROM
ArchiveDataOut834N1
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834N1History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END




--ArchiveDataOut834ACT
DELETE FROM
ArchiveDataOut834ACT
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834ACTHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END




--ArchiveDataOut834INS
DELETE FROM
ArchiveDataOut834INS
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834INSHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END




--ArchiveDataOut834NM1
DELETE FROM
ArchiveDataOut834NM1
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834NM1History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834PER
DELETE FROM
ArchiveDataOut834PER
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834PERHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834N3
DELETE FROM
ArchiveDataOut834N3
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834N3History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834N4
DELETE FROM
ArchiveDataOut834N4
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834N4History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834DMG
DELETE FROM
ArchiveDataOut834DMG
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834DMGHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END




--ArchiveDataOut834ICM
DELETE FROM
ArchiveDataOut834ICM
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834ICMHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834AMT
DELETE FROM
ArchiveDataOut834AMT
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834AMTHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834HLH
DELETE FROM
ArchiveDataOut834HLH
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834HLHHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834LUI
DELETE FROM
ArchiveDataOut834LUI
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834LUIHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834DSB
DELETE FROM
ArchiveDataOut834DSB
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834DSBHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834HD
DELETE FROM
ArchiveDataOut834HD
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834HDHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834IDC
DELETE FROM
ArchiveDataOut834IDC
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834IDCHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834LX
DELETE FROM
ArchiveDataOut834LX
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834LXHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834PLA
DELETE FROM
ArchiveDataOut834PLA
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834PLAHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834COB
DELETE FROM
ArchiveDataOut834COB
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834COBHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834SE
DELETE FROM
ArchiveDataOut834SE
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834SEHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834ISA
DELETE FROM
ArchiveDataOut834ISA
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834ISAHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834IEA
DELETE FROM
ArchiveDataOut834IEA
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834IEAHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834GS
DELETE FROM
ArchiveDataOut834GS
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834GSHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834GE
DELETE FROM
ArchiveDataOut834GE
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834GEHistory
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834TA1
DELETE FROM
ArchiveDataOut834TA1
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834TA1History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834AK1
DELETE FROM
ArchiveDataOut834AK1
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834AK1History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834AK2
DELETE FROM
ArchiveDataOut834AK2
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834AK2History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END



--ArchiveDataOut834AK3
DELETE FROM
ArchiveDataOut834AK3
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834AK3History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END


--ArchiveDataOut834AK4
DELETE FROM
ArchiveDataOut834AK4
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834AK4History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END

--ArchiveDataOut834AK5
DELETE FROM
ArchiveDataOut834AK5
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834AK5History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END

--ArchiveDataOut834AK9
DELETE FROM
ArchiveDataOut834AK9
WHERE	PersonsID in (@intPersonsID)

IF(@intFileLoadLogID > 0)
BEGIN
	DELETE FROM
	ArchiveDataOut834AK9History
	WHERE	PersonsID in (@intPersonsID)
	AND	mapFileLoadLogID = @intFileLoadLogID
END