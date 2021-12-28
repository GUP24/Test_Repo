CREATE PROCEDURE Stage.sp_834_InsertINS
								(
								@intEmployersID 	int, 
								@intJobsID 			int,
								@intFileLoadLogID	int,
								@intTestMode		int,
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

SET		@intLoopID = 8
SET		@intSegmentID = 9

EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobsID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	INSERT	INTO DataOut834INS(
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
		[INS01_Yes_No_Cond_Resp_Code],
		[INS02_Individual_Relat_Code],
		[INS03_Maintenance_Type_Code],
		[INS04_Maintain_Reason_Code],
		[INS05_Benefit_Status_Code],
		[INS06_Medicare_Plan_Code],
		[INS07_COBRA_Qual_Event_Code],
		[INS08_Employment_Status_Code],
		[INS09_Student_Status_Code],
		[INS10_Yes_No_Cond_Resp_Code],
		[INS11_Date_Time_Format_Qual],
		[INS12_Date_Time_Period],
		[INS13_Confident_Code],
		[INS14_City_Name],
		[INS15_State_Or_Prov_Code],
		[INS16_Country_Code],
		[INS17_Number],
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
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				E.[PersonsID],                                                    -- [PersonsID]
				E.[MapperID],                                           -- [SubscriberMapperID]
				1,                                                 -- [IsSubscriber]
				E.[MapperID],                                              -- [PersonsMapperID]
				NULL,                                           -- [DependentsMapperID]
				E.[MapperID],                                                     -- [MapperID]
				@intLoopID,                                                    -- [mapLoopID]
				@intSegmentID,                                                 -- [mapSegmentID]
				0,                                           -- [SegmentRepeatCount]
				@numIsaRecordID,                                                  -- [IsaRecordID]
				@numGsRecordID,                                                   -- [GsRecordID]
				@numStRecordID,                                                   -- [StRecordID]
				@numParentRecordID,                                               -- [ParentRecordID]
				'Y',                                  -- [INS01_Yes_No_Cond_Resp_Code]
				'0',                                  -- [INS02_Individual_Relat_Code]
				'030',                                  -- [INS03_Maintenance_Type_Code]
				E.PersonStatusID,                                   -- [INS04_Maintain_Reason_Code]
				E.PersonStatusID,                                    -- [INS05_Benefit_Status_Code]
				'E',                                     -- [INS06_Medicare_Plan_Code]
				NULL,                                   -- [INS07_COBRA_Qual_Event_Code]
				E.PersonStatusID,                                 -- [INS08_Employment_Status_Code]
				NULL,                                    -- [INS09_Student_Status_Code]
				NULL,                                  -- [INS10_Yes_No_Cond_Resp_Code]
				'D8',                                  -- [INS11_Date_Time_Format_Qual]
				E.DeathDate,                                       -- [INS12_Date_Time_Period]
				NULL,                                         -- [INS13_Confident_Code]
				NULL,                                              -- [INS14_City_Name]
				NULL,                                     -- [INS15_State_Or_Prov_Code]
				NULL,                                           -- [INS16_Country_Code]
				NULL,                                                 -- [INS17_Number]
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
		FROM 	DataOutBAFFEmployees E
		WHERE	mapJobsID = @intJobsID
		)

	INSERT	INTO DataOut834INS(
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
		[INS01_Yes_No_Cond_Resp_Code],
		[INS02_Individual_Relat_Code],
		[INS03_Maintenance_Type_Code],
		[INS04_Maintain_Reason_Code],
		[INS05_Benefit_Status_Code],
		[INS06_Medicare_Plan_Code],
		[INS07_COBRA_Qual_Event_Code],
		[INS08_Employment_Status_Code],
		[INS09_Student_Status_Code],
		[INS10_Yes_No_Cond_Resp_Code],
		[INS11_Date_Time_Format_Qual],
		[INS12_Date_Time_Period],
		[INS13_Confident_Code],
		[INS14_City_Name],
		[INS15_State_Or_Prov_Code],
		[INS16_Country_Code],
		[INS17_Number],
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
		SELECT DISTINCT
				@intEmployersID,                                               -- [mapEmployersID]
				@intJobsID,                                                    -- [mapJobsID]
				@intFileLoadLogID,                                             -- [mapFileLoadLogID]
				--RecordID,                                                     -- [RecordID]
				D.[PersonsID],                                                    -- [PersonsID]
				D.[PersonsMapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				D.[PersonsMapperID],                                              -- [PersonsMapperID]
				D.MapperID,                                           -- [DependentsMapperID]
				D.[MapperID],                                                     -- [MapperID]
				@intLoopID,                                                    -- [mapLoopID]
				@intSegmentID,                                                 -- [mapSegmentID]
				0,                                           -- [SegmentRepeatCount]
				@numIsaRecordID,                                                  -- [IsaRecordID]
				@numGsRecordID,                                                   -- [GsRecordID]
				@numStRecordID,                                                   -- [StRecordID]
				@numParentRecordID,                                               -- [ParentRecordID]
				'N',                                  -- [INS01_Yes_No_Cond_Resp_Code]
				D.DependentRelationID,                                  -- [INS02_Individual_Relat_Code]
				'030',                                  -- [INS03_Maintenance_Type_Code]
				'20',                                   -- [INS04_Maintain_Reason_Code]
				'A',                                    -- [INS05_Benefit_Status_Code]
				'E',                                     -- [INS06_Medicare_Plan_Code]
				NULL,                                   -- [INS07_COBRA_Qual_Event_Code]
				'FT',                                 -- [INS08_Employment_Status_Code]
				NULL,                                    -- [INS09_Student_Status_Code]
				NULL,                                  -- [INS10_Yes_No_Cond_Resp_Code]
				NULL,                                  -- [INS11_Date_Time_Format_Qual]
				NULL,                                       -- [INS12_Date_Time_Period]
				NULL,                                         -- [INS13_Confident_Code]
				NULL,                                              -- [INS14_City_Name]
				NULL,                                     -- [INS15_State_Or_Prov_Code]
				NULL,                                           -- [INS16_Country_Code]
				NULL,                                                 -- [INS17_Number]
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
		FROM 	DataOutBAFFDependents D
		WHERE	mapJobsID = @intJobsID
		)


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