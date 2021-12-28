CREATE PROCEDURE Stage.sp_834_InsertREF_2000_SubscriberNumber
								(
								@intEmployersID 	int, 
								@intJobsID 			int,
								@intFileLoadLogID	int,
								@intTestMode		int,
								--@varREF02			varchar(30),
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
DECLARE	@intLoopID			int
DECLARE	@intSegmentID		int
DECLARE	@varTimeCode		varchar(15)


SET		@intLoopID = 8
SET		@intSegmentID = 10



EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobsID, @intSegmentID

IF	@intValidSegment = 1
	BEGIN

	INSERT	INTO DataOut834REF(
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
		[REF01_Reference_Ident_Qual],
		[REF02_Reference_Ident],
		[REF03_Description],
		[REF04_Reference_Identifier],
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
				NULL,                                               -- [ParentRecordID]
				'OF',                                   -- [REF01_Reference_Ident_Qual]
				E.SSN,                                        -- [REF02_Reference_Ident]
				NULL,                                            -- [REF03_Description]
				NULL,                                   -- [REF04_Reference_Identifier]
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


	INSERT	INTO DataOut834REF(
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
		[REF01_Reference_Ident_Qual],
		[REF02_Reference_Ident],
		[REF03_Description],
		[REF04_Reference_Identifier],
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
				E.[PersonsMapperID],                                           -- [SubscriberMapperID]
				0,                                                 -- [IsSubscriber]
				E.[PersonsMapperID],                                              -- [PersonsMapperID]
				E.[MapperID],                                           -- [DependentsMapperID]
				E.[MapperID],                                                     -- [MapperID]
				@intLoopID,                                                    -- [mapLoopID]
				@intSegmentID,                                                 -- [mapSegmentID]
				0,                                           -- [SegmentRepeatCount]
				@numIsaRecordID,                                                  -- [IsaRecordID]
				@numGsRecordID,                                                   -- [GsRecordID]
				@numStRecordID,                                                   -- [StRecordID]
				NULL,                                               -- [ParentRecordID]
				'OF',                                   -- [REF01_Reference_Ident_Qual]
				E.EmployeeSSN,                                        -- [REF02_Reference_Ident]
				NULL,                                            -- [REF03_Description]
				NULL,                                   -- [REF04_Reference_Identifier]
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
		FROM 	DataOutBAFFDependents E
		WHERE	mapJobsID = @intJobsID
		)

--	RETURN @@IDENTITY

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