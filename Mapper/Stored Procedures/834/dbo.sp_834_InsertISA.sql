CREATE PROCEDURE Stage.sp_834_InsertISA
								(
								@intEmployersID 	int, 
								@intJobsID 			int,
								@intFileLoadLogID	int,
								@intTestMode		int,
								@varISA01			varchar(30),
								@varISA02			varchar(30),
								@varISA03			varchar(30),
								@varISA04			varchar(30),
								@varISA05			varchar(30),
								@varISA06			varchar(30),
								@varISA07			varchar(30),
								@varISA08			varchar(30),
								@varISA11			varchar(30),
								@varISA12			varchar(30),
								@varISA13			varchar(30),
								@varISA14			varchar(30),
								@varISA16			varchar(30)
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
	

SET		@intLoopID = 1
SET		@intSegmentID = 62

EXEC 	@intValidSegment = sp_834_br_JobSegmentExists @intJobsID, @intSegmentID
IF	@intValidSegment = 1 
	BEGIN
	
	/**********************
		Validate the Length's
	**********************/
	SET	@varISA01 = SUBSTRING(@varISA01 + '  ',1,2)
	SET	@varISA02 = SUBSTRING(@varISA02 + '          ',1,10)
	SET	@varISA03 = SUBSTRING(@varISA03 + '  ',1,2)
	SET	@varISA04 = SUBSTRING(@varISA04 + '          ',1,10)
	SET	@varISA05 = SUBSTRING(@varISA05 + '  ',1,2)
	SET	@varISA06 = SUBSTRING(@varISA06 + '               ',1,15)
	SET	@varISA07 = SUBSTRING(@varISA07 + '  ',1,2)
	SET	@varISA08 = SUBSTRING(@varISA08 + '               ',1,15)
	SET	@varISA11 = SUBSTRING(@varISA11 + ' ',1,1)
	SET	@varISA12 = SUBSTRING(@varISA12 + '     ',1,5)
	SET	@varISA13 = SUBSTRING(@varISA13 + '         ',1,9)
	SET	@varISA14 = SUBSTRING(@varISA14 + ' ',1,1)
	SET	@varISA16 = SUBSTRING(@varISA16 + ' ',1,1)
	/*		
	SELECT '@varISA01 = ', LEN('-' + @varISA01 + '-') - 2 AS [L]
	SELECT '@varISA02 = ', LEN('-' + @varISA02 + '-') - 2 AS [L]
	SELECT '@varISA03 = ', LEN('-' + @varISA03 + '-') - 2 AS [L]
	SELECT '@varISA04 = ', LEN('-' + @varISA04 + '-') - 2 AS [L]
	SELECT '@varISA05 = ', LEN('-' + @varISA05 + '-') - 2 AS [L]
	SELECT '@varISA06 = ', LEN('-' + @varISA06 + '-') - 2 AS [L]
	SELECT '@varISA07 = ', LEN('-' + @varISA07 + '-') - 2 AS [L]
	SELECT '@varISA08 = ', LEN('-' + @varISA08 + '-') - 2 AS [L]
	SELECT '@varISA11 = ', LEN('-' + @varISA11 + '-') - 2 AS [L]
	SELECT '@varISA12 = ', LEN('-' + @varISA12 + '-') - 2 AS [L]
	SELECT '@varISA13 = ', LEN('-' + @varISA13 + '-') - 2 AS [L]
	SELECT '@varISA14 = ', LEN('-' + @varISA14 + '-') - 2 AS [L]
	SELECT '@varISA16 = ', LEN('-' + @varISA16 + '-') - 2 AS [L]
	*/	
	
	SET	@varDate = CONVERT(varchar,GetDate(),12)
	SET	@varTime = CONVERT(varchar,GetDatE(),108)

	SET	@varTime = REPLACE(@varTime,':','')
	SET	@varTime = LEFT(@varTime,4)

	IF	(@intTestMode = 0)
		SET	@varTestMode = 'P'
	ELSE
		SET	@varTestMode = 'T'

	INSERT	INTO DataOut834ISA(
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
		[ISA01_Author_Info_Qualifier],
		[ISA02_Author_Information],
		[ISA03_Security_Info_Qual],
		[ISA04_Security_Information],
		[ISA05_Interchange_ID_Qual],
		[ISA06_Interchange_Sender_ID],
		[ISA07_Interchange_ID_Qual],
		[ISA08_Interchange_Receiver_ID],
		[ISA09_Interchange_Date],
		[ISA10_Interchange_Time],
		[ISA11_Inter_Ctrl_Stand_Ident],
		[ISA12_Inter_Version_Num],
		[ISA13_Inter_Ctrl_Number],
		[ISA14_Ack_Requested],
		[ISA15_Usage_Indicator],
		[ISA16_Component_Elem_Sepera],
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
		NULL,                                                  -- [IsaRecordID]
		NULL,                                                   -- [GsRecordID]
		NULL,                                                   -- [StRecordID]
		NULL,                                               -- [ParentRecordID]
		@varISA01,                                  -- [ISA01_Author_Info_Qualifier]
		@varISA02,                                     -- [ISA02_Author_Information]
		@varISA03,                                     -- [ISA03_Security_Info_Qual]
		@varISA04,                                   -- [ISA04_Security_Information]
		@varISA05,                                    -- [ISA05_Interchange_ID_Qual]
		@varISA06,                                  -- [ISA06_Interchange_Sender_ID]
		@varISA07,                                    -- [ISA07_Interchange_ID_Qual]
		@varISA08,                                -- [ISA08_Interchange_Receiver_ID]
		@varDate,                                       -- [ISA09_Interchange_Date]
		@varTime,                                       -- [ISA10_Interchange_Time]
		@varISA11,                                 -- [ISA11_Inter_Ctrl_Stand_Ident]
		@varISA12,                                      -- [ISA12_Inter_Version_Num]
		@varISA13,                                      -- [ISA13_Inter_Ctrl_Number]
		@varISA14,                                          -- [ISA14_Ack_Requested]
		@varTestMode,                                        -- [ISA15_Usage_Indicator]
		@varISA16,                                  -- [ISA16_Component_Elem_Sepera]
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