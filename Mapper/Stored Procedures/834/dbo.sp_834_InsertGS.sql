CREATE PROCEDURE Stage.sp_834_InsertGS
								(
								@intEmployersID 	int, 
								@intJobsID 			int,
								@intFileLoadLogID	int,
								@intTestMode		int,
								@varGS01			varchar(30),
								@varGS02			varchar(30),
								@varGS03			varchar(30),
								@varGS06			varchar(30),
								@varGS07			varchar(30),
								@varGS08			varchar(30),
								@numIsaRecordID		numeric,
								@numParentRecordID	numeric		--IsaRecordID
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
	
DECLARE	@intGSCount			int

SET		@intLoopID = 2
SET		@intSegmentID = 64



EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobsID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	SET	@varDate = CONVERT(varchar,GetDate(),112)
	SET	@varTime = CONVERT(varchar,GetDatE(),108)

	SET	@varTime = REPLACE(@varTime,':','')
	SET	@varTime = LEFT(@varTime,6)
	

	INSERT	INTO DataOut834GS(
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
		[GS01_Functional_ID_Code],
		[GS02_Application_Sends_Code],
		[GS03_Application_Recs_Code],
		[GS04_Date],
		[GS05_Time],
		[GS06_Group_Ctrl_Number],
		[GS07_Responsible_Agency_Code],
		[GS08_Ver_Release_ID_Code],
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
		NULL,                                                   -- [GsRecordID]
		NULL,                                                   -- [StRecordID]
		@numParentRecordID,                                               -- [ParentRecordID]
		@varGS01,                                      -- [GS01_Functional_ID_Code]
		@varGS02,                                  -- [GS02_Application_Sends_Code]
		@varGS03,                                   -- [GS03_Application_Recs_Code]
		@varDate,                                                    -- [GS04_Date]
		@varTime,                                                    -- [GS05_Time]
		@varGS06,                                       -- [GS06_Group_Ctrl_Number]
		@varGS07,                                 -- [GS07_Responsible_Agency_Code]
		@varGS08,                                     -- [GS08_Ver_Release_ID_Code]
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