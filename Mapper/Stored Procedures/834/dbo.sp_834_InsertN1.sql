CREATE PROCEDURE Stage.sp_834_InsertN1
								(
								@intEmployersID 	int, 
								@intJobsID 			int,
								@intFileLoadLogID	int,
								@intTestMode		int,
								@intLoopID			int,
								@intSegmentID		int,
								@varN101			varchar(30),
								@varN102			varchar(60),
								@varN103			varchar(30),
								@varN104			varchar(80),
								@numIsaRecordID		numeric,
								@numGsRecordID		numeric,
								@numStRecordID		numeric,
								@numParentRecordID	numeric	--STRecordID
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
DECLARE	@varTimeCode		varchar(15)


EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobsID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	INSERT	INTO DataOut834N1(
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
		[N101_Entity_ID_Code],
		[N102_Name],
		[N103_ID_Code_Qualifier],
		[N104_ID_Code],
		[N105_Entity_Relat_Code],
		[N106_Entity_ID_Code],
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
		@varN101,                                          -- [N101_Entity_ID_Code]
		@varN102,                                                    -- [N102_Name]
		@varN103,                                       -- [N103_ID_Code_Qualifier]
		@varN104,                                                 -- [N104_ID_Code]
		NULL,                                       -- [N105_Entity_Relat_Code]
		NULL,                                          -- [N106_Entity_ID_Code]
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