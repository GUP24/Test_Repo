create procedure stage.sp_JobLogic_Brevard_County_C05_834_Walgreens_RX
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
Purpose :	This Proc will run Job specific logic for the 834 data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors : 	Christopher Richards 	10/1/2003  
  
History: 	Christopher Richards 	10/1/2003 		Created

			Jason Carden			10/7/2005		Modified Per TD #270
													-Added UPDATE statement for REF02_Reference_Ident
													-Included sp_834_CopyREF
											
			Richard W Collins		10/28/2005		Modified per TD #360 - Changed Member Identification # from 0K2137 to 0K3722 
													ITG #31101
													
			Richard W Collins		10/31/2005		Modified per TD #384 - Added New AdditionalInformation to the copied REF loops for 
													Changed Member Identification # (ITG #31101)
													
			  
  			Richard W Collins		06/27/2006		Modified
  			Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 43
SET		@intJobsID 			= 438
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Brevard_County_C05_834_Walgreens_RX]	@intEmployersID, 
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
	SET		@intJobsID 			= 438
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

DECLARE @varGS03    varchar(60)  

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Brevard_County_C05_834_Walgreens_RX'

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

/*************************************************************************
	INSERT MULTIPLE ST/SE Loops per Location for Brevard County Walgreens
	weirdos
*************************************************************************/
DECLARE @intTotalRecords 	int
DECLARE @intCurRecord  		int
DECLARE @varLocName  		varchar(100)
DECLARE	@intPass  			int  

SET @intTotalRecords = 0
SET @intCurRecord = 0

SET @varLogMsg = 'MULTIPLE ST/SE Loops per Location'

CREATE TABLE #t
(
	RecordID Int Identity(1,1) NOT NULL,
	LocationName varchar(255) NULL
)

INSERT INTO  #t (LocationName)
SELECT  DISTINCT BAFFEM.LocationName  
FROM	DataOut834INS INS 
		INNER JOIN DataOutSingleBAFFEmployees BAFFEM 
					ON	INS.[mapJobsID] = BAFFEM.[mapJobsID]
					AND	INS.[MapperID] 	= BAFFEM.[MapperID]
					AND	INS.[IsSubscriber] = 1
					AND	INS.[IncludeInFile] = 1
WHERE   BAFFEM.mapJobsID = @intJobsID
Order By BAFFEM.LocationName ASC
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert Locations into #t', 1, -1, @@ERROR
	
SELECT 	@intTotalRecords = Count(*)
FROM	#t

SET @intPass = 0  
  
WHILE (@intCurRecord < @intTotalRecords)
BEGIN
	
	SET @intCurRecord = @intCurRecord + 1
	
	SELECT @varLocName = t.[LocationName]
	FROM	#t as t
	WHERE	t.[RecordID]  = @intCurRecord
	

	
	IF @intPass > 0  
	  BEGIN  
	   SET @varStID = '000' + CAST((@intPass + 1) as varchar)  
	   
	   SET @varLogMsg = 'MULTIPLE ST/SE Loops per Location - Assigning ' + @varLocName + ' as STID = ' + @varStID
	   /* ST  **/  
	   EXEC @numStRecordID = sp_834_InsertST @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
	             @varST02 = @varStID,   
	             @numIsaRecordID = @numIsaRecordID,   
	             @numGsRecordID = @numGsRecordID,   
	             @numParentRecordID = @numGsRecordID  
	   /*** BGN  **/  
	   EXEC sp_834_InsertBGN @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
	         @varBGN01 = '00',   
	         @varBGN08 = @varBGN08,   
	         @intSendTimeCode = 1,   
	         @numIsaRecordID = @numIsaRecordID,   
	         @numGsRecordID = @numGsRecordID,   
	         @numStRecordID = @numStRecordID,   
	         @numParentRecordID = @numStRecordID  
	   /*** REF ***/  
	   EXEC sp_834_InsertREF_TransactionSetPolicyNumber @intEmployersID, @intJobsID,   
	                @intLogLoadID, @intTestMode,   
	                @varREF02 = '6201',   
	                @numIsaRecordID = @numIsaRecordID,   
	                @numGsRecordID = @numGsRecordID,   
	                @numStRecordID = @numStRecordID,   
	                @numParentRecordID = @numStRecordID        
	   /*** 1000 A - Sponsor Name   *******************/  
	   EXEC sp_834_InsertN1_1000A_SponsorName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
	             'P5',    --@varN101,   
	             'Brevard County, BOCC', --@varN102,   
	             'ZZ',    --@varN103,   
	             '59-6000523',  --@varN104,   
	             @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
	   /******************* 1000 B - Payer Name   *******************/  
	   EXEC sp_834_InsertN1_1000B_PayerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
	             'IN',    --@varN101,   
	             '',  --@varN102,   
	             'FI',   --@varN103,   
	             '36-4049815', --@varN104,   
	             @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
	   /******************* 1000 C - TPA / Broker Name *******************/  
	   EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
	                 'TV',     --@varN101,   
	                 'UNUMPROVIDENT CAMPUS', --@varN102,   
	                 'FI',     --@varN103,   
	                 '01-0278678',   --@varN104,   
	                 @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
	   /************************ SE ************************/  
	   EXEC sp_834_InsertSE @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
	         @varSE02 = @varStID,   
	         @numIsaRecordID = @numIsaRecordID,   
	         @numGsRecordID = @numGsRecordID,   
	         @numStRecordID = @numStRecordID,   
	         @numParentRecordID = @numStRecordID--@numGsRecordID  
	    
	   UPDATE DOINS  
	   SET  StRecordID   = @numStRecordID,  
	     ParentRecordID  = @numStRecordID  
	   FROM DataOut834INS DOINS  
	     INNER JOIN DataOutSingleBAFFEmployees EM  
	   ON DOINS.mapJobsID = EM.mapJobsID  
	      AND DOINS.PersonsMapperID = EM.PersonsMapperID  
	   WHERE DOINS.mapJobsID = @intJobsID  
	   AND  EM.LocationName = @varLocName  
	   
	   	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Insert Locations into #t', 1, -1, @@ERROR
	     
	  END  
	    
  	SET @intPass = @intPass + 1  
	
END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	  
  
DROP Table #t


/************************
Update the RecordID's (ParentRecordID)
************************/
SET @varLogMsg = '834 Update Linked RecordIDs'

EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
					@intJobsID, 
					8 --8 is the INS Loop
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg						

SET @varLogMsg = '834 Update Linked RecordIDs for ST only'


/**** Call the same Update Linked - But Recurse will update the ST stuff only - ****/  
EXEC sp_834_Update_Linked_RecordID @intEmployersID,   
         @intJobsID,   
         8, --8 is the INS Loop,  
         1  
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	



SET @varLogMsg = '834 correct Segment distribution in SE for DTP'

UPDATE 	DTP
SET		stRecordID = INS.[stRecordID]
FROM	DataOut834INS INS 
		INNER JOIN  DataOut834DTP DTP
			ON INS.[mapJobsID] = DTP.[mapJobsID]
			AND INS.[PersonsID] = DTP.[PersonsID]
WHERE	INS.[mapJobsID] = @intJobsID
AND		INS.[stRecordID] != DTP.[stRecordID]

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	
	

SET @varLogMsg = '834 correct Segment distribution in SE for REF'

UPDATE 	REF
SET		stRecordID = INS.[stRecordID]
FROM	DataOut834INS INS 
		INNER JOIN  DataOut834REF REF
			ON INS.[mapJobsID] = REF.[mapJobsID]
			AND INS.[PersonsID] = REF.[PersonsID]
WHERE	INS.[mapJobsID] = @intJobsID
AND		INS.[stRecordID] != REF.[stRecordID]

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


	
SET @varLogMsg = '834 Update Count for SE'

EXEC sp_834_UpdateCountForSE  @intEmployersID,   
         @intJobsID  
  
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


SET @varLogMsg = '834 Update Count for GE'

/****Update the GE Count *****/  
SELECT @intSTCount = COUNT(*)  
FROM DataOut834ST  
WHERE mapJobsID = @intJobsID  
AND  IncludeInFile = 1  

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	  



SET @varLogMsg = '834 Update GE01_Number_Of_TS_Included'


UPDATE DO  
SET  GE01_Number_Of_TS_Included = @intSTCount  
FROM DataOut834GE DO  
WHERE mapJobsID = @intJobsID  

					
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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

go
dba.stagetodbo
go
