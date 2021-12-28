CREATE PROCEDURE [Stage].[sp_834_InsertDuplicateBGN]
						(
						@intJobsID 	int,
						@intSourceStID 	int,
						@intCopyStID 	int
						)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

History:	Nathan Johnson		09/28/2004	Created



*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE	@varDate			varchar(30)
DECLARE	@varTime			varchar(30)
DECLARE	@varTestMode		varchar(5)

INSERT INTO DataOut834BGN
	(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
--	[RecordID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[DependentsMapperID],
	[MapperID],
	[mapLoopID],
	[mapSegmentID],
	[mapDMTableID],
	[LoopRepeatCount],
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
	[AdditionalInformation],
	[CampusProductsID],
	[CampusOptionsID],
	[CampuseeCoverageLevelsID],
	[ProcessOrder],
	[IncludeInFile],
	[ArchiveData]
--	[ErrorFlag],
--	[ActionFlag]
	)
SELECT
	[mapEmployersID],    		-- [mapEmployersID]
	[mapJobsID],   			-- [mapJobsID]
	[mapFileLoadLogID],    		-- [mapFileLoadLogID]
--	[RecordID],    			-- [RecordID]
	[PersonsID],    		-- [PersonsID]
	[SubscriberMapperID],    	-- [SubscriberMapperID]
	[IsSubscriber],    		-- [IsSubscriber]
	[PersonsMapperID],    		-- [PersonsMapperID]
	[DependentsMapperID],    	-- [DependentsMapperID]
	[MapperID],    			-- [MapperID]
	[mapLoopID],    		-- [mapLoopID]
	[mapSegmentID],    		-- [mapSegmentID]
	[mapDMTableID],    		-- [mapDMTableID]
	[LoopRepeatCount],    		-- [LoopRepeatCount]
	[SegmentRepeatCount],    	-- [SegmentRepeatCount]
	[IsaRecordID],    		-- [IsaRecordID]
	[GsRecordID],    		-- [GsRecordID]
	@intCopyStID,    		-- [StRecordID]
	@intCopyStID,    		-- [ParentRecordID]
	[BGN01_TS_Purpose_Code],    	-- [BGN01_TS_Purpose_Code]
	[BGN02_Reference_Ident],    	-- [BGN02_Reference_Ident]
	[BGN03_Date],    		-- [BGN03_Date]
	[BGN04_Time],    		-- [BGN04_Time]
	[BGN05_Time_Code],    		-- [BGN05_Time_Code]
	[BGN06_Reference_Ident],    	-- [BGN06_Reference_Ident]
	[BGN07_Transaction_Type_Code], 	-- [BGN07_Transaction_Type_Code]
	[BGN08_Action_Code],    	-- [BGN08_Action_Code]
	[BGN09_Security_Level_Code],	-- [BGN09_Security_Level_Code]
	[ProductBAFFCode],    		-- [ProductBAFFCode]
	[OptionBAFFCode],    		-- [OptionBAFFCode]
	[CoverageLevelBAFFCode],    	-- [CoverageLevelBAFFCode]
	[AdditionalInformation],    	-- [AdditionalInformation]
	[CampusProductsID],    		-- [CampusProductsID]
	[CampusOptionsID],    		-- [CampusOptionsID]
	[CampuseeCoverageLevelsID],	-- [CampuseeCoverageLevelsID]
	1,    		-- [ProcessOrder]
	1,    		-- [IncludeInFile]
	1    		-- [ArchiveData]
--	[ErrorFlag],    		-- [ErrorFlag]
--	[ActionFlag]    		-- [ActionFlag]
FROM 	DataOut834BGN
WHERE 	mapJobsID = @intJobsID
AND	StRecordID = @intSourceStID
AND	IncludeInFile = 1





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
			WHEN 1 THEN 'Error inserting the Duplicate BGN Segment'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
Exec DBA.StagetoDBO
GO