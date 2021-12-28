CREATE PROCEDURE [Stage].[sp_JobLogic_Brevard_County_C11_834_Walgreens_RX]
        (  
        @intEmployersID  as int,   
        @intJobsID    as int,  
        @intLogLoadID  as int,  
        @intTestMode  as int,  
        @intAuditMode  as int,  
        @intTrackChanges  as int  
        )  


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the 834 data 
			feed from Brevard to Walgreens RX

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors : 	Richard W Collins		12/27/2006		TD #1692 (BAEDI) and ITG #45938

			Bobby Viall				04/02/2007		TD #2105 (BAEDI) - Added logic to HD05 to cover split dependent coverage.
										- When optionID = 24,26,28,30, dependents need to be excluded from the feed.
			Eric Vaughn				04/07/2008		TD #2893 (BAEDI) - Updated HD05 logic based on new CG.

			Bobby Viall				12/29/2008		TD #3340 (BAEDI) - Updated REF02 logic for new hardcoded value.

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 43
SET		@intJobsID 			= 994
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Brevard_County_C11_834_Walgreens_RX]	@intEmployersID, 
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
DECLARE @intSTCount    			int  

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 43
	SET		@intJobsID 			= 994
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

DECLARE @varGS03    varchar(60)  

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Brevard_County_C11_834_Walgreens_RX'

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
		
SET @varGS03 = ''  
IF @intTestMode = 1  
 SET @varGS03 = 'BCBCC'  
ELSE  
  IF @intTestMode = 0  
  SET @varGS03 = 'Brevard Commissioners'  
    
    
/*******************************
		ISA
*******************************/
SET @varLogMsg = '834 Header Mapping'		

EXEC @numIsaRecordID = sp_834_InsertISA @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
          @varISA01 = '00',   
          @varISA02 = '',   
          @varISA03 = '00',   
          @varISA04 = '',   
          @varISA05 = 'ZZ',   
          @varISA06 = '6201CTYBRE',   
          @varISA07 = 'ZZ',   
          @varISA08 = '03WHI834',  
          @varISA11 = 'U',   
          @varISA12 = '00401',   
          @varISA13 = @varIsaID,   
          @varISA14 = '1',   
          @varISA16 = '>'  



/************************  
 GS  
************************/  
EXEC @numGsRecordID = sp_834_InsertGS @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
          @varGS01 = 'BE',   
          @varGS02 = '01-0278678',   
          @varGS03 = 'WHI',   
          @varGS06 = @varGsID,   
          @varGS07 = 'X',   
          @varGS08 = '004010X095A1',   
          @numIsaRecordID = @numIsaRecordID,   
          @numParentRecordID = @numIsaRecordID  
  
/***********************  
 ST  
***********************/  
EXEC @numStRecordID = sp_834_InsertST @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
          @varST02 = @varStID,   
          @numIsaRecordID = @numIsaRecordID,   
          @numGsRecordID = @numGsRecordID,   
          @numParentRecordID = @numGsRecordID  
  
/*********************  
 BGN  
*********************/  
EXEC sp_834_InsertBGN @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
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


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		




/*********************
	BGN
*********************/
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber @intEmployersID, @intJobsID,   
             @intLogLoadID, @intTestMode,   
             @varREF02 = '6201',   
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
/*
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

	
*/
/*******************
	1000 A - Sponsor Name
*******************/
SET @varLogMsg = '834 Loop 1000 Mapping'

EXEC sp_834_InsertN1_1000A_SponsorName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
          'P5',    --@varN101,   
          'Brevard County, BOCC', --@varN102,   
          'ZZ',    --@varN103,   
          '59-6000523',  --@varN104,   
          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
					
	
/*******************  
 1000 B - Payer Name  
*******************/  
EXEC sp_834_InsertN1_1000B_PayerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
          'IN',    --@varN101,   
          '',  --@varN102,   
          'FI',   --@varN103,   
          '36-4049815', --@varN104,   
          @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
  
/*******************  
 1000 C - TPA / Broker Name  
*******************/  
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
              'TV',     --@varN101,   
              'UNUMPROVIDENT CAMPUS', --@varN102,   
              'FI',     --@varN103,   
              '01-0278678',   --@varN104,   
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

UPDATE DO  
SET  REF03_Description = NULL  
FROM DataOut834REF DO  
WHERE mapJobsID = @intJobsID  
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update REF03 = NULL', 1, -1, @@ERROR
  
/*****************************************
	Write Update and Insert
*****************************************/
UPDATE DO
SET DO.[REF02_Reference_Ident] = '0B6201',
	DO.[ProcessOrder] = 1
from DataOutSingleBAFFEmployees BAFFEM
INNER JOIN DataOut834REF DO 	ON BAFFEM.[mapEmployersID] = DO.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = DO.[mapJobsID]
				AND BAFFEM.[MapperID] = DO.[SubscriberMapperID]
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[mapLoopID] = 8
AND DO.[mapSegmentID] = 12
AND DO.[isSubscriber] = 1
AND DO.[REF01_Reference_Ident_Qual] = 'ZZ'
AND BAFFEM.[ClassID] IN ('4','5')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update REF02_Reference_Ident = 0B6201 Sub.', 1, -1, @@ERROR
	
UPDATE DO
SET DO.[REF02_Reference_Ident] = '0B6201',
	DO.[ProcessOrder] = 1
from DataOutSingleBAFFEmployees BAFFEM
INNER JOIN DataOut834REF DO 	ON BAFFEM.[mapEmployersID] = DO.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = DO.[mapJobsID]
				AND BAFFEM.[MapperID] = DO.[SubscriberMapperID]
INNER JOIN DataOutSingleBAFFDependents BAFFDE 	ON BAFFEM.[mapEmployersID] = BAFFDE.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = BAFFDE.[mapJobsID]
				AND BAFFEM.[PersonsID] = BAFFDE.[PersonsID]
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[mapLoopID] = 8
AND DO.[mapSegmentID] = 12
AND DO.[isSubscriber] = 0
AND BAFFDE.[DependentRelationID] IN ('2','8')
AND DO.[REF01_Reference_Ident_Qual] = 'ZZ'
AND BAFFEM.[ClassID] IN ('5','9')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update REF02_Reference_Ident = 0B6201 Dep.', 1, -1, @@ERROR
	
/**********************************************************
	Insert new REF*ZZ
	-- TD #384
	-- Added new AdditionalInformation values to distinguish between
		REF*ZZ loops.  The 1st REF*ZZ AdditionalInformation = 'ZZ'
		the 2nd = 'ZZ2' and the 3rd 'ZZ3'
**********************************************************/
EXEC sp_834_CopyREF @intJobsID, 8, 12, 'ZZ', '0B6201', '0K3722', 'ZZ2',2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert new REF*ZZ 2nd', 1, -1, @@ERROR
	
EXEC sp_834_CopyREF @intJobsID, 8, 12, 'ZZ', '0B6201', '0M1', 'ZZ3',3
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert new REF*ZZ 3rd', 1, -1, @@ERROR

/**********************************************************
 	TD #2105
	Update each REF02 with Dates per ISD
**********************************************************/

UPDATE DO
SET DO.[REF02_Reference_Ident] = '0B' + '20060101' + '6201'
from DataOutSingleBAFFEmployees BAFFEM
INNER JOIN DataOut834REF DO 	ON BAFFEM.[mapEmployersID] = DO.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = DO.[mapJobsID]
				AND BAFFEM.[MapperID] = DO.[SubscriberMapperID]
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[mapLoopID] = 8
AND DO.[mapSegmentID] = 12
--AND DO.[isSubscriber] = 1
AND DO.[REF01_Reference_Ident_Qual] = 'ZZ'
AND DO.[REF02_Reference_Ident] = '0B6201'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update REF02_Reference_Ident = 0B6201+OrgDate5 + 6201', 1, -1, @@ERROR

UPDATE DO
SET DO.[REF02_Reference_Ident] = '0K' + '20090101' + '47896'
from DataOutSingleBAFFEmployees BAFFEM
INNER JOIN DataOut834REF DO 	ON BAFFEM.[mapEmployersID] = DO.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = DO.[mapJobsID]
				AND BAFFEM.[MapperID] = DO.[SubscriberMapperID]
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[mapLoopID] = 8
AND DO.[mapSegmentID] = 12
--AND DO.[isSubscriber] = 1
AND DO.[REF01_Reference_Ident_Qual] = 'ZZ'
AND DO.[REF02_Reference_Ident] = '0K3722'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update REF02_Reference_Ident = 0K+OrgDate5 + 3722', 1, -1, @@ERROR

UPDATE DO
SET DO.[REF02_Reference_Ident] = '0M' + CONVERT(varchar, CAST(BAFFEM.[MedicareBBeginDate] AS datetime), 112) + '1'
from DataOutSingleBAFFEmployees BAFFEM
INNER JOIN DataOut834REF DO 	ON BAFFEM.[mapEmployersID] = DO.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = DO.[mapJobsID]
				AND BAFFEM.[MapperID] = DO.[SubscriberMapperID]
				AND	BAFFEM.[OrgField5] = '0M1'
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[mapLoopID] = 8
AND DO.[mapSegmentID] = 12
--AND DO.[isSubscriber] = 1
AND DO.[REF01_Reference_Ident_Qual] = 'ZZ'
AND DO.[REF02_Reference_Ident] = '0M1'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update REF02_Reference_Ident = 0M1+MedicareBBeginDate', 1, -1, @@ERROR

UPDATE DO
SET DO.[REF02_Reference_Ident] = '0M' + CONVERT(varchar, CAST(BAFFEM.[MedicareBBeginDate] AS datetime), 112) + '0'
from DataOutSingleBAFFEmployees BAFFEM
INNER JOIN DataOut834REF DO 	ON BAFFEM.[mapEmployersID] = DO.[mapEmployersID]
				AND BAFFEM.[mapJobsID] = DO.[mapJobsID]
				AND BAFFEM.[MapperID] = DO.[SubscriberMapperID]
				AND	BAFFEM.[OrgField5] = '0M0'
WHERE DO.[mapJobsID] = @intJobsID
AND DO.[mapLoopID] = 8
AND DO.[mapSegmentID] = 12
--AND DO.[isSubscriber] = 1
AND DO.[REF01_Reference_Ident_Qual] = 'ZZ'
AND DO.[REF02_Reference_Ident] = '0M1'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update REF02_Reference_Ident = 0M0+MedicareBBeginDate', 1, -1, @@ERROR


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/**********************************************************
 	TD #2893
	Set HD05 = ESP where there is only 1 Dependent and the DependentRelationID = 2
	HD05_Coverage_Level_Code = 'FAM' is handled within 834 Conversions for Job
**********************************************************/

SET @varLogMsg = 'Set HD05 = ESP where there is only 1 Dependent and the DependentRelationID = 2' 

UPDATE	HD
SET		HD.HD05_Coverage_Level_Code = 'ESP'
FROM		DataOut834HD HD
			INNER JOIN DataOutBAFFDependents BAFFDE
				ON		HD.mapJobsID = BAFFDE.mapJobsID
				AND		HD.PersonsMapperID = BAFFDE.PersonsMapperID
				AND 		BAFFDE.DependentRelationID = 2
			INNER JOIN DataOutBAFFDependentCoverage BAFFDC
				ON		HD.mapJobsID = BAFFDC.mapJobsID
				AND		HD.PersonsMapperID = BAFFDC.PersonsMapperID
WHERE	HD.mapJobsID = @intJobsID
	AND 	HD.IsSubscriber = 1
	AND 	HD.HD05_Coverage_Level_Code = 'FAM'
	AND		BAFFDC.ProductsID = '1'
	AND 	BAFFDE.PersonsMapperID IN
			(
			SELECT 	BAFFDE1.PersonsMapperID
			FROM 		DataOutBAFFDependents BAFFDE1
						INNER JOIN DataOutBAFFDependentCoverage BAFFDC1
							ON		BAFFDE1.mapJobsID = BAFFDC1.mapJobsID
							AND		BAFFDE1.PersonsMapperID = BAFFDC1.PersonsMapperID
							AND		BAFFDE1.DependentsMapperID = BAFFDC1.DependentsMapperID
							AND		BAFFDC1.ProductsID = '1'
			WHERE 	BAFFDE1.PersonsMapperID = BAFFDE.PersonsMapperID
				AND		BAFFDE1.DependentRelationID = 2
				AND 	BAFFDC1.CoverageEndDate IS NULL
			GROUP BY 	BAFFDE1.PersonsMapperID
			)
	AND		BAFFDE.PersonsMapperID IN
			(
			SELECT 	BAFFDE1.PersonsMapperID
			FROM 		DataOutBAFFDependents BAFFDE1
						INNER JOIN DataOutBAFFDependentCoverage BAFFDC1
							ON		BAFFDE1.mapJobsID = BAFFDC1.mapJobsID
							AND		BAFFDE1.PersonsMapperID = BAFFDC1.PersonsMapperID
							AND		BAFFDE1.DependentsMapperID = BAFFDC1.DependentsMapperID
							AND		BAFFDC1.ProductsID = '1'
			WHERE 	BAFFDE1.PersonsMapperID = BAFFDE.PersonsMapperID
				AND 	BAFFDC1.CoverageEndDate IS NULL
			GROUP BY 	BAFFDE1.PersonsMapperID
			HAVING COUNT(*) = 1
						
			)
			
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/**********************************************************
 	TD #2893
	Set HD05 = SPO where there is only 1 Dependent and the DependentRelationID = 2
	HD05_Coverage_Level_Code = 'CHD' is handled within 834 Conversions for Job
**********************************************************/

SET @varLogMsg = 'Set HD05 = SPO where there is only 1 Dependent and the DependentRelationID = 2' 

UPDATE	HD
SET		HD.HD05_Coverage_Level_Code = 'SPO'
FROM		DataOut834HD HD
			INNER JOIN DataOutBAFFDependents BAFFDE
				ON		HD.mapJobsID = BAFFDE.mapJobsID
				AND		HD.PersonsMapperID = BAFFDE.PersonsMapperID
				AND 		BAFFDE.DependentRelationID = 2
			INNER JOIN DataOutBAFFDependentCoverage BAFFDC
				ON		HD.mapJobsID = BAFFDC.mapJobsID
				AND		HD.PersonsMapperID = BAFFDC.PersonsMapperID
WHERE	HD.mapJobsID = @intJobsID
	AND 	HD.IsSubscriber = 1
	AND 	HD.HD05_Coverage_Level_Code = 'CHD'
	AND		BAFFDC.ProductsID = '1'
	AND 	BAFFDE.PersonsMapperID IN
			(
			SELECT 	BAFFDE1.PersonsMapperID
			FROM 		DataOutBAFFDependents BAFFDE1
						INNER JOIN DataOutBAFFDependentCoverage BAFFDC1
							ON		BAFFDE1.mapJobsID = BAFFDC1.mapJobsID
							AND		BAFFDE1.PersonsMapperID = BAFFDC1.PersonsMapperID
							AND		BAFFDE1.DependentsMapperID = BAFFDC1.DependentsMapperID
							AND		BAFFDC1.ProductsID = '1'
			WHERE 	BAFFDE1.PersonsMapperID = BAFFDE.PersonsMapperID
				AND	BAFFDE1.DependentRelationID = 2
				AND 	BAFFDC1.CoverageEndDate IS NULL
			GROUP BY 	BAFFDE1.PersonsMapperID
			)
	AND		BAFFDE.PersonsMapperID IN
			(
			SELECT 	BAFFDE1.PersonsMapperID
			FROM 		DataOutBAFFDependents BAFFDE1
						INNER JOIN DataOutBAFFDependentCoverage BAFFDC1
							ON		BAFFDE1.mapJobsID = BAFFDC1.mapJobsID
							AND		BAFFDE1.PersonsMapperID = BAFFDC1.PersonsMapperID
							AND		BAFFDE1.DependentsMapperID = BAFFDC1.DependentsMapperID
							AND		BAFFDC1.ProductsID = '1'
			WHERE 	BAFFDE1.PersonsMapperID = BAFFDE.PersonsMapperID
				AND 	BAFFDC1.CoverageEndDate IS NULL
			GROUP BY 	BAFFDE1.PersonsMapperID
			HAVING COUNT(*) = 1
						
			)

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/**********************************************************
 	TD #2893
	Set HD05 = SPC where there are 2 Dependents and the DependentRelationID's are 1/25/97 & 2
	HD05_Coverage_Level_Code = 'CHD' is handled within 834 Conversions for Job
**********************************************************/

SET @varLogMsg = 'Set HD05 = SPC where there are Dependents with DependentRelationID = 1,25 and/or 97 AND 2' 

UPDATE	HD
SET		HD.HD05_Coverage_Level_Code = 'SPC'
FROM		DataOut834HD HD
			INNER JOIN DataOutBAFFDependents BAFFDE
				ON		HD.mapJobsID = BAFFDE.mapJobsID
				AND		HD.PersonsMapperID = BAFFDE.PersonsMapperID
				AND 		BAFFDE.DependentRelationID IN (1, 2)
			INNER JOIN DataOutBAFFDependentCoverage BAFFDC
				ON		HD.mapJobsID = BAFFDC.mapJobsID
				AND		HD.PersonsMapperID = BAFFDC.PersonsMapperID
WHERE	HD.mapJobsID = @intJobsID
	AND 	HD.IsSubscriber = 1
	AND 	HD.HD05_Coverage_Level_Code = 'CHD'
	AND		BAFFDC.ProductsID = '1'
	AND 	BAFFDE.PersonsMapperID IN
			(
			SELECT 	BAFFDE1.PersonsMapperID
			FROM 		DataOutBAFFDependents BAFFDE1
						INNER JOIN DataOutBAFFDependentCoverage BAFFDC1
							ON		BAFFDE1.mapJobsID = BAFFDC1.mapJobsID
							AND		BAFFDE1.PersonsMapperID = BAFFDC1.PersonsMapperID
							AND		BAFFDE1.DependentsMapperID = BAFFDC1.DependentsMapperID
							AND		BAFFDC1.ProductsID = '1'
			WHERE 	BAFFDE1.PersonsMapperID = BAFFDE.PersonsMapperID
				AND		BAFFDE1.DependentRelationID = 2
				AND 	BAFFDC1.CoverageEndDate IS NULL
			GROUP BY 	BAFFDE1.PersonsMapperID
			)
	AND 	BAFFDE.PersonsMapperID IN
			(
			SELECT 	BAFFDE1.PersonsMapperID
			FROM 		DataOutBAFFDependents BAFFDE1
						INNER JOIN DataOutBAFFDependentCoverage BAFFDC1
							ON		BAFFDE1.mapJobsID = BAFFDC1.mapJobsID
							AND		BAFFDE1.PersonsMapperID = BAFFDC1.PersonsMapperID
							AND		BAFFDE1.DependentsMapperID = BAFFDC1.DependentsMapperID
							AND		BAFFDC1.ProductsID = '1'
			WHERE 	BAFFDE1.PersonsMapperID = BAFFDE.PersonsMapperID
				AND		BAFFDE1.DependentRelationID IN (1,25,97)
				AND 	BAFFDC1.CoverageEndDate IS NULL
			GROUP BY 	BAFFDE1.PersonsMapperID
			)

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/**********************************************************
 	TD #2893
	Set HD05 = ECH where there are 2 Dependents and the DependentRelationID's are 1/25/97 & NOT 2
	HD05_Coverage_Level_Code = 'FAM' is handled within 834 Conversions for Job
**********************************************************/

SET @varLogMsg = 'Set HD05 = ECH where there are Dependents with DependentRelationID = 1, 25 and/or 97 and NOT 2' 

UPDATE	HD
SET		HD.HD05_Coverage_Level_Code = 'ECH'
FROM		DataOut834HD HD
			INNER JOIN DataOutBAFFDependents BAFFDE
				ON		HD.mapJobsID = BAFFDE.mapJobsID
				AND		HD.PersonsMapperID = BAFFDE.PersonsMapperID
				AND 		BAFFDE.DependentRelationID IN (1, 2)
			INNER JOIN DataOutBAFFDependentCoverage BAFFDC
				ON		HD.mapJobsID = BAFFDC.mapJobsID
				AND		HD.PersonsMapperID = BAFFDC.PersonsMapperID
WHERE	HD.mapJobsID = @intJobsID
	AND 	HD.IsSubscriber = 1
	AND 	HD.HD05_Coverage_Level_Code = 'FAM'
	AND		BAFFDC.ProductsID = '1'
	AND 	BAFFDE.PersonsMapperID IN
			(
			SELECT 	BAFFDE1.PersonsMapperID
			FROM 		DataOutBAFFDependents BAFFDE1
						INNER JOIN DataOutBAFFDependentCoverage BAFFDC1
							ON		BAFFDE1.mapJobsID = BAFFDC1.mapJobsID
							AND		BAFFDE1.PersonsMapperID = BAFFDC1.PersonsMapperID
							AND		BAFFDE1.DependentsMapperID = BAFFDC1.DependentsMapperID
							AND		BAFFDC1.ProductsID = '1'
			WHERE 	BAFFDE1.PersonsMapperID = BAFFDE.PersonsMapperID
				AND		BAFFDE1.DependentRelationID IN (1,25,97)
				AND 	BAFFDC1.CoverageEndDate IS NULL
			GROUP BY 	BAFFDE1.PersonsMapperID
			)
	AND 	BAFFDE.PersonsMapperID NOT IN
			(
			SELECT 	BAFFDE1.PersonsMapperID
			FROM 		DataOutBAFFDependents BAFFDE1
						INNER JOIN DataOutBAFFDependentCoverage BAFFDC1
							ON		BAFFDE1.mapJobsID = BAFFDC1.mapJobsID
							AND		BAFFDE1.PersonsMapperID = BAFFDC1.PersonsMapperID
							AND		BAFFDE1.DependentsMapperID = BAFFDC1.DependentsMapperID
							AND		BAFFDC1.ProductsID = '1'
			WHERE 	BAFFDE1.PersonsMapperID = BAFFDE.PersonsMapperID
				AND	BAFFDE1.DependentRelationID = 2
				AND 	BAFFDC1.CoverageEndDate IS NULL
			GROUP BY 	BAFFDE1.PersonsMapperID
			)

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




/**********************************************************
 	TD #2105
	When optionID = 24,26,28,30, dependents need to be excluded from the feed.
**********************************************************/

SET @varLogMsg = 'When optionID = 24,26,28,30, dependents need to be excluded from the feed' 

UPDATE 	INS  
SET 	INS.IncludeInFile = 188
FROM 	DataOut834INS INS
	INNER JOIN	DataOut834HD HD
		ON 	INS.mapJobsID = HD.mapJobsID
		AND	INS.PersonsMapperID = HD.PersonsMapperID
		AND	INS.DependentsMapperID = HD.DependentsMapperID
WHERE 	HD.OptionBAFFCode IN ('24','26','28','30')
	AND	INS.mapJobsID = @intJobsID
	AND	INS.IsSubscriber = 0
	AND	INS.IncludeInFile = 1

-- Propagate flag to all segments.  
EXEC sp_834_ChangeIncludeInFileFlag @intEmployersID, @intJobsID, 'DataOut834INS', 188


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

/*
SET @varLogMsg = '834 Pre Track Changes Job Logic'




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/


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