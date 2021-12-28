CREATE PROCEDURE [Stage].[sp_834_InsertDuplicateN1Segments]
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

INSERT INTO DataOut834N1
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
	[N101_Entity_ID_Code],
	[N102_Name],
	[N103_ID_Code_Qualifier],
	[N104_ID_Code],
	[N105_Entity_Relat_Code],
	[N106_Entity_ID_Code],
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
	[N101_Entity_ID_Code],    	-- [N101_Entity_ID_Code]
	[N102_Name],    		-- [N102_Name]
	[N103_ID_Code_Qualifier],   	-- [N103_ID_Code_Qualifier]
	[N104_ID_Code],    		-- [N104_ID_Code]
	[N105_Entity_Relat_Code],    	-- [N105_Entity_Relat_Code]
	[N106_Entity_ID_Code],    	-- [N106_Entity_ID_Code]
	[ProductBAFFCode],    		-- [ProductBAFFCode]
	[OptionBAFFCode],    		-- [OptionBAFFCode]
	[CoverageLevelBAFFCode],    	-- [CoverageLevelBAFFCode]
	[AdditionalInformation],    	-- [AdditionalInformation]
	[CampusProductsID],    		-- [CampusProductsID]
	[CampusOptionsID],    		-- [CampusOptionsID]
	[CampuseeCoverageLevelsID],	-- [CampuseeCoverageLevelsID]
	1,    				-- [ProcessOrder]
	1,    				-- [IncludeInFile]
	1    				-- [ArchiveData]
--	[ErrorFlag],    		-- [ErrorFlag]
--	[ActionFlag]    		-- [ActionFlag]
FROM 	DataOut834N1
WHERE 	mapJobsID = @intJobsID
AND	StRecordID = @intSourceStID
AND	mapSegmentID in (5,6,7)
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
			WHEN 1 THEN 'Error inserting the Duplicate N1 Segment'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
Exec DBA.StagetoDBO
GO