CREATE PROCEDURE stage.sp_FC_ANSI_GetActiveSegmentsForLoop
								(
								@intJobsID 	as int,
								@intLoopID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will get unique filenames that need to be archived

Inputs  :   JobID
		
Returns :   None

Authors	:	Christopher Richards		6/13/2002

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



SELECT	S.mapSegmentID,
		S.mapTablesID,
		S.SegmentName,
		S.UsageType,
		S.MaxRepeat,
		T.TableName,
		T.ArchiveTableName,
		T.HistoryTableName,
		T.mapRecordTypesID,
		RT.RecordType,
		RT.Description,
		LS.mapLoopID
FROM	mapSegment S
		INNER JOIN mapTables T ON S.mapTablesID = T.mapTablesID
		INNER JOIN mapRecordTypes RT ON t.mapRecordTypesID = RT.mapRecordTypesID
		INNER JOIN mapLoopSegment LS ON S.mapSegmentID = LS.mapSegmentID
		INNER JOIN mapJobsSegment JS ON S.mapSegmentID = JS.mapSegmentID
WHERE	JS.mapJobsID = @intJobsID
AND		LS.mapLoopID = @intLoopID
AND		JS.ActiveSegment = 1
ORDER BY 
		LS.ProcessOrder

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
			WHEN 1 THEN 'Error There was a Problem getting the FileName'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
