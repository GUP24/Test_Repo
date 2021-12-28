CREATE PROCEDURE Stage.sp_834_InsertACT
								(
								@intEmployersID 	int, 
								@intJobsID 			int,
								@intFileLoadLogID	int,
								@intTestMode		int,
								@varACT01			varchar(30),
								@varACT06			varchar(30),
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
DECLARE	@intLoopID			int
DECLARE	@intSegmentID		int

SET		@intLoopID = 7
SET		@intSegmentID = 8

EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobsID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	INSERT	INTO DataOut834ACT(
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
		[ACT01_Account_Number],
		[ACT02_Name],
		[ACT03_ID_Code_Qualifier],
		[ACT04_ID_Code],
		[ACT05_Acct_Number_Qualifier],
		[ACT06_Account_Number],
		[ACT07_Description],
		[ACT08_Payment_Method_Code],
		[ACT09_Benefit_Status_Code],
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
		@varACT01,                                         -- [ACT01_Account_Number]
		NULL,                                                   -- [ACT02_Name]
		NULL,                                      -- [ACT03_ID_Code_Qualifier]
		NULL,                                                -- [ACT04_ID_Code]
		NULL,                                  -- [ACT05_Acct_Number_Qualifier]
		@varACT06,                                         -- [ACT06_Account_Number]
		NULL,                                            -- [ACT07_Description]
		NULL,                                    -- [ACT08_Payment_Method_Code]
		NULL,                                    -- [ACT09_Benefit_Status_Code]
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