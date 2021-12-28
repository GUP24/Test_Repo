CREATE PROCEDURE Stage.sp_834_InsertBGN
								(
								@intEmployersID 	int, 
								@intJobsID 			int,
								@intFileLoadLogID	int,
								@intTestMode		int,
								@varBGN01			varchar(30),
								@varBGN08			varchar(30),
								@intSendTimeCode	int,
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,
								@numStRecordID		numeric,
								@numParentRecordID	numeric	--GsRecordID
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

DECLARE	@varDate			varchar(30)
DECLARE	@varTime			varchar(30)
DECLARE	@varTestMode		varchar(5)

DECLARE	@intValidSegment	int
DECLARE	@intLoopID			int
DECLARE	@intSegmentID		int
DECLARE	@varTimeCode		varchar(15)


SET		@intLoopID = 3
SET		@intSegmentID = 2



EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobsID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	SET	@varDate = CONVERT(varchar,GetDate(),112)
	SET	@varTime = CONVERT(varchar,GetDatE(),108)

	SET	@varTime = REPLACE(@varTime,':','')
	SET	@varTime = LEFT(@varTime,6)
	
	IF (@intSendTimeCode = 1)
		SET	@varTimeCode = 'ET'
	ELSE
		SET	@varTimeCode = ''

	INSERT	INTO DataOut834BGN(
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
		[BGN01_TS_Purpose_Code],
		[BGN02_Reference_Ident],
		[BGN03_Date],
		[BGN04_Time],
		[BGN05_Time_Code],
		[BGN06_Reference_Ident],
		[BGN07_Transaction_Type_Code],
		[BGN08_Action_Code],
		[BGN09_Security_Level_Code],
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
	VALUES
		(
		@intEmployersID,                                               -- [mapEmployersID]
		@intJobsID,                                                    -- [mapJobsID]
		@intFileLoadLogID,                                             -- [mapFileLoadLogID]
		--RecordID,                                                     -- [RecordID]
		NULL,                                                    -- [PersonsID]
		NULL,                                           -- [SubscriberMapperID]
		NULL,                                                 -- [IsSubscriber]
		NULL,                                              -- [PersonsMapperID]
		NULL,                                           -- [DependentsMapperID]
		NULL,                                                     -- [MapperID]
		@intLoopID,                                                    -- [mapLoopID]
		@intSegmentID,                                                 -- [mapSegmentID]
		0,                                           -- [SegmentRepeatCount]
		@numIsaRecordID,                                                  -- [IsaRecordID]
		@numGsRecordID,                                                   -- [GsRecordID]
		@numStRecordID,                                                   -- [StRecordID]
		@numParentRecordID,                                               -- [ParentRecordID]
		@varBGN01,                                        -- [BGN01_TS_Purpose_Code]
		@intFileLoadLogID,                                        -- [BGN02_Reference_Ident]
		@varDate,                                                   -- [BGN03_Date]
		@varTime,                                                   -- [BGN04_Time]
		@varTimeCode,                                              -- [BGN05_Time_Code]
		NULL,                                        -- [BGN06_Reference_Ident]
		NULL,                                  -- [BGN07_Transaction_Type_Code]
		@varBGN08,                                            -- [BGN08_Action_Code]
		NULL,                                    -- [BGN09_Security_Level_Code]
		NULL,                                              -- [ProductBAFFCode]
		NULL,                                               -- [OptionBAFFCode]
		NULL,                                        -- [CoverageLevelBAFFCode]
		NULL,                                             -- [CampusProductsID]
		NULL,                                              -- [CampusOptionsID]
		NULL,                                     -- [CampuseeCoverageLevelsID]
		NULL,                                                 -- [ProcessOrder]
		1,                                                -- [IncludeInFile]
		1,                                                  -- [ArchiveData]
		NULL,                                                           -- [ErrorFlag]
		NULL                                                            -- [ActionFlag]
		)
	
	RETURN @@IDENTITY

	END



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
GO
Exec DBA.StagetoDBO
GO