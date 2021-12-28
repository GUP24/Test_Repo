CREATE PROCEDURE [STAGE].[sp_JobLogic_Plane_NFI_C01_834_Core_Aetna]
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  


AS

/******************************************************************
Purpose :	This Proc will run Job specific logic for the 834 
			data feed from **NFI** to **Aetna**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W. Collins			10/28/2008	TD #3170

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 10008
SET		@intJobsID 			= 1263
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_Plane_NFI_C01_834_Core_Aetna]	@intEmployersID, 
															@intJobsID,
															@intLogLoadID,
															@intTestMode,
															@intAuditMode,
															@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C				numeric

DECLARE	@varIsaID				varchar(15)
DECLARE	@varGsID				varchar(15)
DECLARE	@varStID				varchar(15)

DECLARE	@varBGN08				varchar(2)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

DECLARE	@intFileLoadLogID		int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 10008
	SET		@intJobsID 			= 1263
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 1
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET	@intFileLoadLogID = @intLogLoadID

SET @varStoredProc = 'sp_JobLogic_Plane_NFI_C01_834_Core_Aetna'

SET @varLogMsg = 'sp_834_GetInterchangeCtrlNumber'	

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
										@intJobsID, 
										@varIsaID OUTPUT       
					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
SET	@varGsID = '1'
SET	@varStID = '0001'

IF	@intAuditMode IS NULL
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END

SET	@varBGN08 = ''
IF	@intAuditMode = 1
	SET	@varBGN08 = '4'
ELSE
	IF @intAuditMode = 0
		SET @varBGN08 = '2'
		

/*******************************
		ISA
*******************************/
SET @varLogMsg = '834 Header Mapping'		

EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '          ', 
										@varISA03 = '00', 
										@varISA04 = '          ', 
										@varISA05 = '30', 
										@varISA06 = '010278678', 
										@varISA07 = '30', 
										@varISA08 = '042064683', 
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '0', 
										@varISA16 = '>'


/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = '010278678', 
										@varGS03 = 'NFI', 
										@varGS06 = @varGsID, 
										@varGS07 = 'X', 
										@varGS08 = '004010X095A1', 
										@numIsaRecordID = @numIsaRecordID, 
										@numParentRecordID = @numIsaRecordID
	

/***********************
	ST
***********************/
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varST02 = @varStID, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numParentRecordID = @numGsRecordID


/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN					@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varBGN01 = '00', 
										@varBGN08 = @varBGN08, 
										@intSendTimeCode = 1, 
										@numIsaRecordID = @numIsaRecordID, 
										@numGsRecordID = @numGsRecordID, 
										@numStRecordID = @numStRecordID, 
										@numParentRecordID = @numStRecordID
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState 		@intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


/*********************
	BGN
*********************/
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intLogLoadID, @intTestMode, 
													@varREF02 = '0718698+SI+0367662', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg								

													
/******************
	DTP - File Effective Date
******************/
SET @varLogMsg = '834 File Effective Date'

DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
											@varDTP01		= '007',
											-- @varDTP03		= '20000101',
											@varDTP03		= @varCurrentDate,
											@numIsaRecordID 	= @numIsaRecordID, 
											@numGsRecordID 		= @numGsRecordID, 
											@numStRecordID 		= @numStRecordID, 
											@numParentRecordID 	= @numStRecordID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 	@varLogMsg							


/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'NFI', 		--@varN102, 
										'ZZ', 			--@varN103, 
										'222543994', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'AETNA',	--@varN102, 
										'FI',			--@varN103, 
										'953402799',		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
														'TV',			--@varN101, 
														'UNUM Plane.biz',	--@varN102, 
														'FI',			--@varN103, 
														'010278678',		--@varN104, 
														@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg 						

							
/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		834 Conversions
*************************************************************************/
SET @varLogMsg = '834 Conversions for Job'

EXEC sp_834_Conversion		@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	834 Field Conversions
*************************************************************************/
SET @varLogMsg = '834 Field Conversions'

EXEC sp_834_FieldConversion	@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	Pre track changes Job Logic  (normally all custom logic done HERE)
*************************************************************************/

SET @varLogMsg = '834 Pre Track Changes Job Logic'


DECLARE @intPbBeforeElections		int

EXEC	sp_mapGetDBRegValue 	
				@intEmployersID, 
				@intJobsID, 
				'pbBeforeElections',  	
				@intPbBeforeElections OUTPUT

IF(ISNULL(@intPbBeforeElections,'') = '1')
BEGIN
	UPDATE 	DTP348
	SET		DTP03_Date_Time_Period				= '20080101'
	FROM	DataOut834DTP DTP348
	WHERE	DTP348.mapJobsID					= @intJobsID
	AND		DTP348.DTP01_Date_Time_Qualifier	= '348'
	AND		DTP348.IncludeInFile				= 1
END
ELSE	
BEGIN
	UPDATE 	DTP348
	SET		DTP03_Date_Time_Period				= '20090101'
	FROM	DataOut834DTP DTP348
	WHERE	DTP348.mapJobsID					= @intJobsID
	AND		DTP348.DTP01_Date_Time_Qualifier	= '348'
	AND		DTP348.IncludeInFile				= 1
END


-- Set HD03 Values for HMO

UPDATE 	HD
SET		HD03_Insurance_Line_Code = 'HMO'
FROM	DataOut834HD HD
WHERE	HD.[mapJobsID] = @intJobsID
AND		HD.[CoverageLevelBAFFCode] in ('9','10','33','34','35','36','37','38','39','40','41','42')
AND		HD.[ProcessOrder] = 1


-- Set HD05 Values EMP

UPDATE 	HD
SET		HD05_Coverage_Level_Code = 'EMP'
FROM	DataOut834HD HD
WHERE	HD.[mapJobsID] = @intJobsID
AND 	HD.[IsSubscriber] = 1
AND		HD.[CoverageLevelBAFFCode] in ('2','4','6','8','10','12','14','16','18','20','22','24','26','28','30','32','34','36','38','40','42','44','46','48','50','52','54','56','58','60','62','64','66','68','70')

-- Set HD05 Values FAM

UPDATE 	HD
SET		HD05_Coverage_Level_Code = 'FAM'
FROM	DataOut834HD HD
WHERE	HD.[mapJobsID] = @intJobsID
AND 	HD.[IsSubscriber] = 1
AND		HD.[CoverageLevelBAFFCode] in ('1','3','5','7','9','11','13','15','17','19','21','23','25','27','29','31','33','35','37','39','41','43','45','47','49','51','53','55','57','59','61','63','65','67','69')


-- HD04 Logic

UPDATE HD
SET		HD04_Plan_Cvrg_Description = ISNULL(c.HD04Value1,'') + ISNULL(c.HD04Value2,'') + ISNULL(c.HD04Value3,'') + ISNULL(c.HD04Value4,'') + ISNULL(c.HD04Value5,'') + ISNULL(c.HD04Value6,'')
FROM	DataOut834HD HD
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON 	BAFFEM.[PersonsID] 			= 	HD.[PersonsID]
		INNER JOIN carNFIC01AetnaHD04 c
			ON	c.[InfoField1] 				= 	BAFFEM.[InfoField1]
			AND c.[InfoField4] 				= 	BAFFEM.[InfoField4]
			AND c.[CoreTypeID] 				= 	HD.[ProcessOrder]
		INNER JOIN carNFIC01CvgLvlGroups cvg
			on 	cvg.[CvgLvlGroupID] 		= 	c.[CvgLevelGroupID]
			and cvg.[eeCoverageLevelID] 	= 	HD.CoverageLevelBAFFCode
WHERE HD.[mapJobsID] = @intJobsID
AND	  HD.[ProcessOrder] in (1,3)


-- HD04 Logic

UPDATE HD
SET		HD04_Plan_Cvrg_Description = ISNULL(c.HD04Value1,'') + ISNULL(c.HD04Value2,'') + ISNULL(c.HD04Value3,'') + ISNULL(c.HD04Value4,'') + ISNULL(c.HD04Value5,'') + ISNULL(c.HD04Value6,'')
FROM	DataOut834HD HD
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM
			ON 	BAFFEM.[PersonsID] 			= 	HD.[PersonsID]
		INNER JOIN carNFIC01AetnaHD04 c
			ON	c.[InfoField1] 				= 	BAFFEM.[InfoField1]
			AND c.[InfoField4] 				= 	BAFFEM.[InfoField4]
			AND c.[CoreTypeID] 				= 	HD.[ProcessOrder]
			AND c.[StateCode] LIKE '%' + HD.[AdditionalInformation] + '%'
		INNER JOIN carNFIC01CvgLvlGroups cvg
			on  cvg.[CvgLvlGroupID] 		= 	c.[CvgLevelGroupID]
			and cvg.[eeCoverageLevelID] 	= 	HD.CoverageLevelBAFFCode
WHERE HD.[mapJobsID] = @intJobsID
AND	  HD.[ProcessOrder] in (2)

				



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	834 Track Changes
*************************************************************************/
SET @varLogMsg = '834 Track Changes'	

EXEC sp_TrackChanges_834_Standard	@intEmployersID, @intJobsID, @intTestMode, @intLogLoadID, @intAuditMode
					

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg					


/*************************************************************************
	Post track changes Job Logic 
	(NOT STANDARD 834 Protocol!!!  DO NOT ADD CODE HERE UNLESS WE ARE DOING SPECIAL TC WORK)
*************************************************************************/

SET @varLogMsg = '834 Post Track Changes Job Logic'
/*

SET @varLogMsg = '834 Post Track Changes - Insert DTP349 for those termed HD04 records'
-- Insert DTP349 for those termed HD04 records
INSERT INTO DataOut834DTP (
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	mapLoopID,
	mapSegmentID,
	mapDMTableID,
	LoopRepeatCount,
	SegmentRepeatCount,
	IsaRecordID,
	GsRecordID,
	StRecordID,
	ParentRecordID,
	DTP01_Date_Time_Qualifier,
	DTP02_Date_Time_Format_Qual,
	DTP03_Date_Time_Period,
	ProductBAFFCode,
	OptionBAFFCode,
	CoverageLevelBAFFCode,
	AdditionalInformation,
	CampusProductsID,
	CampusOptionsID,
	CampuseeCoverageLevelsID,
	ProcessOrder,
	IncludeInFile,
	ArchiveData,
	ErrorFlag,
	ActionFlag)
SELECT 
	DTP.mapEmployersID,
	DTP.mapJobsID,
	DTP.mapFileLoadLogID,
	DTP.PersonsID,
	DTP.SubscriberMapperID,
	DTP.IsSubscriber,
	DTP.PersonsMapperID,
	DTP.DependentsMapperID,
	DTP.MapperID,
	DTP.mapLoopID,
	DTP.mapSegmentID,
	CASE DTP.mapDMTableID
		WHEN 113 THEN 115
		WHEN 114 THEN 116
		WHEN 344 THEN 354
		WHEN 349 THEN 359
		WHEN 345 THEN 355
		WHEN 350 THEN 360
	END,
	DTP.LoopRepeatCount,
	DTP.SegmentRepeatCount,
	DTP.IsaRecordID,
	DTP.GsRecordID,
	DTP.StRecordID,
	DTP.ParentRecordID,
	'349',
	DTP.DTP02_Date_Time_Format_Qual,
	'20081231',
	DTP.ProductBAFFCode,
	DTP.OptionBAFFCode,
	DTP.CoverageLevelBAFFCode,
	DTP.AdditionalInformation,
	DTP.CampusProductsID,
	DTP.CampusOptionsID,
	DTP.CampuseeCoverageLevelsID,
	DTP.ProcessOrder + 1,
	1,
	DTP.ArchiveData,
	DTP.ErrorFlag,
	DTP.ActionFlag
FROM	DataOut834DTP DTP
	--	INNER JOIN DataOut834HD HD
	--		ON 	HD.[mapJobsID] = DTP.[mapJobsID]
	--		AND	HD.[MapperID] = DTP.[MapperID]
WHERE	DTP.[mapJobsID] = @intJobsID
AND		DTP.ActionFlag = 'T'
AND		DTP01_Date_Time_Qualifier = '348'
AND		DTP03_Date_Time_Period = '20080101'
--AND		HD04_Plan_Cvrg_Description != '1'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
*/


UPDATE	DTP
SET		DTP03_Date_Time_Period = '20081231'
FROM	DataOut834DTP DTP
WHERE	[mapJobsID] = @intJobsID
AND		DTP01_Date_Time_Qualifier = '349'
AND		DTP03_Date_Time_Period = '20080101'

-- Insert DTP349 for all HD04 = 1
/*
UPDATE	DTP
SET		DTP03_Date_Time_Period = '20081231',
		IncludeInFile = 1
FROM	DataOut834DTP DTP
		INNER JOIN DataOut834HD HD
			ON 	HD.[PersonsID] = DTP.[PersonsID]
			AND	HD.[RecordID] = DTP.[ParentRecordID]
WHERE	HD.[mapJobsID] = @intJobsID
AND		HD04_Plan_Cvrg_Description = '1'
AND		DTP01_Date_Time_Qualifier = '349'

-- Add Mapping from existing coverage in Archive to New coverage in DO HD

UPDATE	HD
SET		HD04_Plan_Cvrg_Description = ADOHD.HD04_Plan_Cvrg_Description 
FROM	DataOut834HD HD
		INNER JOIN ArchiveDataOut834HD ADOHD
			ON HD.PersonsID = ADOHD.PersonsID
			AND HD.ProcessOrder = ADOHD.ProcessOrder
			AND	HD.mapSegmentID = ADOHD.mapSegmentID
WHERE	HD.[mapJobsID] = @intJobsID
AND		HD.[HD04_Plan_Cvrg_Description] = '1'


*/
-- Remove empty loops for HD04 = 1  (No coverages)
SET @varLogMsg = '834 Post Track Changes - Remove empty loops for HD04 = 1  (No coverages)'
UPDATE	HD
SET		IncludeInFile = 6
FROM	DataOut834HD HD
WHERE	HD.[mapJobsID] = @intJobsID
AND		HD04_Plan_Cvrg_Description = '1'
AND		HD.[IncludeInFile] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
-- Remove related loops for DTP  (No coverages)
SET @varLogMsg = '834 Post Track Changes - Remove related loops for DTP  (No coverages)'

UPDATE 	DTP
SET		IncludeInFile = 6
FROM	DataOut834DTP DTP
		INNER JOIN DataOut834HD HD
			ON 	HD.[PersonsID] = DTP.[PersonsID]
			AND	HD.[RecordID] = DTP.[ParentRecordID]
WHERE	HD.[mapJobsID] = @intJobsID
AND		HD04_Plan_Cvrg_Description = '1'
AND		HD.[IncludeInFile] = 6
AND		DTP.[IncludeInFile] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

		
SET @varLogMsg = '834 Post Track Changes Job Logic'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/************************
	SE
************************/
SET @varLogMsg = '834 Trailer Records'

EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
						@varSE02 	= @varStID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID 	= @numGsRecordID, 
						@numStRecordID 	= @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
						@varGE02 	= @varGsID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID 	= @numGsRecordID, 
						@numParentRecordID = @numGsRecordID--@numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
						@varIEA02 = @varIsaID,
						@numIsaRecordID = @numIsaRecordID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/************************
Update the RecordID's (ParentRecordID)
************************/
SET @varLogMsg = '834 Update Linked RecordIDs'

EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
									@intJobsID, 
									8 --8 is the INS Loop

					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


/************************
Update the Count for SE
************************/
SET @varLogMsg = '834 Update Count for SE'
					
EXEC sp_834_UpdateCountForSE		@intEmployersID, 
									@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error There was a Problem with ' + @varLogMsg
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN
