CREATE PROCEDURE stage.sp_834_DataIO_GetSegmentCountForSE
								(
								@intClientID int, 
								@intJobID 		int,
								@numStRecordID	numeric
								)


AS


/******************************************************************
Purpose :	This Proc will get the segment count

Inputs  :   ClientID
			JobID
		
Returns :   None

Authors	:	Bobby Viall			10/06/2010

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@intCount			int
DECLARE	@intSTSegmentCount	int

/*
SELECT	'SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM ' + Name + ' WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

*/

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834ACT WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

--SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834AK1 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
--SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

--SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834AK2 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
--SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

--SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834AK3 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
--SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

--SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834AK4 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
--SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

--SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834AK5 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
--SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

--SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834AK9 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
--SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834AMT WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834BGN WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834COB WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834DMG WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834DSB WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834DTP WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834GE WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834GS WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834HD WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834HLH WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834ICM WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834IDC WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834IEA WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834INS WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834ISA WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834LUI WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834LX WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834N1 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834N3 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834N4 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834NM1 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834PER WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834PLA WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834REF WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834SE WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(RecordID),0) FROM DataIO834ST WHERE mapJobID = @intJobID AND RecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

--SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataIO834TA1 WHERE mapJobID = @intJobID AND StRecordID = @numStRecordID AND IncludeInFile = 1
--SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

--Return the Count of the Segments
RETURN @intSTSegmentCount


ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem inserting the record.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN