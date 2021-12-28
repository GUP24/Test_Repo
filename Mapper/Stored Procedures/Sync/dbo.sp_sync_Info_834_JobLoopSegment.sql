CREATE PROCEDURE stage.sp_sync_Info_834_JobLoopSegment
								(
								@intJobsID 	as int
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

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT	L.mapLoopID,
		S.mapSegmentID,
		LoopNumber,
		RecordType,
		LoopName,
		SegmentName
FROM	mapJobsSegment JS
		INNER JOIN mapSegment S 
			ON JS.mapSegmentID = S.mapSegmentID
		INNER JOIN mapTables T
			ON S.mapTablesID = T.mapTablesID
		INNER JOIN mapRecordTypes RT
			ON T.mapRecordTypesID = RT.mapRecordTypesID
		INNER JOIN mapLoopSegment LS 
			ON LS.mapSegmentID = S.mapSegmentID
		INNER JOIN mapLoop L
			ON L.mapLoopID = LS.mapLoopID
WHERE	mapJobsID = @intJobsID
AND		JS.ActiveSegment = 1
ORDER BY
		L.mapLoopID,
		S.mapSegmentID
		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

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

go
dba.stagetodbo
go
