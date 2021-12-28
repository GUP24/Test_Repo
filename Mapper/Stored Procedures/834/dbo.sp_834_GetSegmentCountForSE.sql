CREATE PROCEDURE [Stage].[sp_834_GetSegmentCountForSE]
								(
								@intEmployersID int, 
								@intJobsID 		int,
								@numStRecordID	numeric
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@intCount			int
DECLARE	@intSTSegmentCount	int

/*
SELECT	'SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM ' + Name + ' WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

*/

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834ACT WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834AK1 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834AK2 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834AK3 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834AK4 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834AK5 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834AK9 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834AMT WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834BGN WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834COB WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834DMG WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834DSB WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834DTP WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834GE WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834GS WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834HD WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834HLH WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834ICM WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834IDC WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834IEA WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834INS WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834ISA WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834LUI WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834LX WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834N1 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834N3 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834N4 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834NM1 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834PER WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834PLA WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834REF WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834SE WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(RecordID),0) FROM DataOut834ST WHERE mapJobsID = @intJobsID AND RecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount

SELECT	@intCount = ISNULL(COUNT(StRecordID),0) FROM DataOut834TA1 WHERE mapJobsID = @intJobsID AND StRecordID = @numStRecordID AND IncludeInFile = 1
SELECT	@intSTSegmentCount = ISNULL(@intSTSegmentCount,0) + @intCount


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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN