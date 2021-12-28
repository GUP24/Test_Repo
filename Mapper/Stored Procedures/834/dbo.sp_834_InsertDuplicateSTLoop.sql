CREATE PROCEDURE Stage.sp_834_InsertDuplicateSTLoop
								(
								@intJobsID 			int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Richard W Collins		11/23/04	Modified
		Changed @varST02 logic to populate with only 4 digits instead of 9

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@varDate			varchar(30)
DECLARE	@varTime			varchar(30)
DECLARE	@varTestMode		varchar(5)

DECLARE	@intSegmentRepeatCount	int
DECLARE	@varST02			varchar(50)
DECLARE	@intST02			int
DECLARE	@numSTRecordID		numeric

/****************************************
	Get Incrementing Numbers
****************************************/
SELECT	TOP 1 
		@intSegmentRepeatCount  = SegmentRepeatCount,
		@varST02				= ST02_TS_Control_Number
FROM	DataOut834ST
WHERE	mapJobsID = @intJobsID
ORDER BY 
		RecordID DESC
		
IF ISNUMERIC(@varST02) = 0
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	
SET	@intST02 = CAST(@varST02 as int) + 1						--Increment the ST Counter

/*
	Richard W Collins	11/23/2004
	Changed to show 4 digits instead of 9
	
	OLD CODE:
	--SET	@varST02 = RIGHT('00000000' + CAST(@intST02 as varchar),9)	--Get the right 9 characters
*/
SET	@varST02 = REPLICATE('0',4-Len(CAST(@intST02 as varchar))) + CAST(@intST02 as varchar)
-- END RWC Mods

SET	@intSegmentRepeatCount = @intSegmentRepeatCount + 1			--Increment the Segment Repeat Counter


/** Create a temp table with the ST Record **/
SELECT	TOP 1 *
INTO	#tmpDOST
FROM	DataOut834ST
WHERE	mapJobsID = @intJobsID
ORDER BY 
		RecordID DESC

/** Create a temp table with the SE Record **/
SELECT	TOP 1 *
INTO	#tmpDOSE
FROM	DataOut834SE
WHERE	mapJobsID = @intJobsID
ORDER BY 
		RecordID DESC


INSERT	INTO DataOut834ST(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[mapLoopID],
	[mapSegmentID],
	[SegmentRepeatCount],
	[IsaRecordID],
	[GsRecordID],
	[StRecordID],
	[ParentRecordID],
	[ST01_TS_ID_Code],
	[ST02_TS_Control_Number],
	[ProductBAFFCode],
	[OptionBAFFCode],
	[CoverageLevelBAFFCode],
	[CampusProductsID],
	[CampusOptionsID],
	[CampuseeCoverageLevelsID],
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT TOP 1
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			--RecordID,						-- [RecordID],
			[PersonsID],
			[SubscriberMapperID],
			[IsSubscriber],
			[PersonsMapperID],
			[DependentsMapperID],
			[MapperID],
			[mapLoopID],
			[mapSegmentID],
			@intSegmentRepeatCount,         -- [SegmentRepeatCount],
			[IsaRecordID],
			[GsRecordID],
			NULL,                           -- [StRecordID],
			[ParentRecordID],
			[ST01_TS_ID_Code],
			@varST02,                       -- [ST02_TS_Control_Number],
			[ProductBAFFCode],
			[OptionBAFFCode],
			[CoverageLevelBAFFCode],
			[CampusProductsID],
			[CampusOptionsID],
			[CampuseeCoverageLevelsID],
			[ProcessOrder],
			1,                              -- [IncludeInFile]
			1,                              -- [ArchiveData]
			NULL,                           -- [ErrorFlag]
			NULL                            -- [ActionFlag]
	FROM	#tmpDOST
	)

SET	@numSTRecordID = @@IDENTITY


/***
Update the ST RecordID withthe Ident
***/
UPDATE 	DataOut834ST
SET		StRecordID = @@IDENTITY
WHERE	RecordID = @@IDENTITY


INSERT	INTO DataOut834SE(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	--[RecordID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[mapLoopID],
	[mapSegmentID],
	[SegmentRepeatCount],
	[IsaRecordID],
	[GsRecordID],
	[StRecordID],
	[ParentRecordID],
	[SE01_Number_Of_Inc_Segs],
	[SE02_TS_Control_Number],
	[ProductBAFFCode],
	[OptionBAFFCode],
	[CoverageLevelBAFFCode],
	[CampusProductsID],
	[CampusOptionsID],
	[CampuseeCoverageLevelsID],
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData],
	[ErrorFlag],
	[ActionFlag]
	)
	(
	SELECT TOP 1
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			--RecordID,						-- [RecordID],
			[PersonsID],
			[SubscriberMapperID],
			[IsSubscriber],
			[PersonsMapperID],
			[DependentsMapperID],
			[MapperID],
			[mapLoopID],
			[mapSegmentID],
			@intSegmentRepeatCount,         -- [SegmentRepeatCount],
			[IsaRecordID],
			[GsRecordID],
			@numSTRecordID,                 -- [StRecordID],
			@numSTRecordID,					-- [ParentRecordID],
			0,                              -- [SE01_Number_Of_Inc_Segs],
			@varST02,                       -- [SE02_TS_Control_Number],
			[ProductBAFFCode],
			[OptionBAFFCode],
			[CoverageLevelBAFFCode],
			[CampusProductsID],
			[CampusOptionsID],
			[CampuseeCoverageLevelsID],
			[ProcessOrder],
			1,                              -- [IncludeInFile],
			1,                              -- [ArchiveData],
			NULL,                           -- [ErrorFlag],
			NULL                            -- [ActionFlag]
	FROM	#tmpDOSE
	)


/****************************
	Drop the Temp Tables
*****************************/
DROP TABLE #tmpDOST
DROP TABLE #tmpDOSE

RETURN @numSTRecordID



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
			WHEN 1 THEN 'Error inserting the Duplicate ST Segment'
			WHEN 2 THEN 'The ST02 Segment is not a number'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
Exec DBA.StagetoDBO
GO