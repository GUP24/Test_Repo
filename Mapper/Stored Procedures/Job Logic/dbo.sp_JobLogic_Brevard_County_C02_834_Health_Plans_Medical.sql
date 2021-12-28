CREATE PROCEDURE [STAGE].[sp_JobLogic_Brevard_County_C02_834_Health_Plans_Medical]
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
Purpose :	This Proc will run Job specific logic for the 834 data feed 
			from Brevard County to Healh Plans Medical

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Christopher Richards	10/1/2003

History:	Christopher Richards	10/1/2003	Created
	
			Nathan Johnson			04/30/2004	Modified
			Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber
			
			Richard W Collins		08/30/2005	Modified
			Per TD #4671 modified to send Product 1, opt 8 in a seperate ST/SE loop
			
			Richard W Collins		06/26/2006	Modified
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
SET		@intJobsID 			= 435
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Brevard_County_C02_834_Health_Plans_Medical]	@intEmployersID, 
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

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 43
	SET		@intJobsID 			= 435
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/

DECLARE	@varGS03				varchar(60)


SET NOCOUNT ON



SET @varStoredProc = 'sp_JobLogic_Brevard_County_C02_834_Health_Plans_Medical'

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

EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varISA01 = '00', 
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = '30', 
										@varISA06 = '01-0278678 ', 
										@varISA07 = 'ZZ', 
										@varISA08 = '59-3401737',
										@varISA11 = 'U', 
										@varISA12 = '00401', 
										@varISA13 = @varIsaID, 
										@varISA14 = '1', 
										@varISA16 = ':'

/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										@varGS01 = 'BE', 
										@varGS02 = '59-6000523', 
										@varGS03 = 'Brevard County', 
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
EXEC sp_834_InsertBGN	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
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
	REF
*********************/

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intLogLoadID, @intTestMode, 
													@varREF02 = 'TPA100', 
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
/*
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

EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'P5', 			--@varN101, 
										'Brevard County, BOCC',	--@varN102, 
										'ZZ', 			--@varN103, 
										'59-6000523', 	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
										'IN', 			--@varN101, 
										'Health First HMO',  --@varN102, 
										'FI',			--@varN103, 
										'593401737',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
														'TV',					--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',					--@varN103, 
														'01-0278678',			--@varN104, 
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
		Custom Conversions
*************************************************************************/

--Don't send PCP if there is none
UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834NM1 DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 53
AND		NM109_ID_Code IS NOT NULL
AND		NM109_ID_Code = '0000'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Dont send PCP if there is none', 1, -1, @@ERROR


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

/*

SET @varLogMsg = '834 Pre Track Changes Job Logic'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/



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
	Richard W Collins		08/30/2005	Modified
	Per TD #4671 modified to send Product 1, opt 8 in a seperate ST/SE loop
************************/

SET @varStID = '0002'
/* ST  **/  
EXEC @numStRecordID = sp_834_InsertST @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
         @varST02 = @varStID,   
         @numIsaRecordID = @numIsaRecordID,   
         @numGsRecordID = @numGsRecordID,   
         @numParentRecordID = @numGsRecordID  
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_834_InsertST - Prod 1, Opt 8 seperate ST/SE Loop', 1, -1, @@ERROR
	
/*** BGN  **/  
EXEC sp_834_InsertBGN @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
		@varBGN01 = '00',   
		@varBGN08 = @varBGN08,   
		@intSendTimeCode = 1,   
		@numIsaRecordID = @numIsaRecordID,   
		@numGsRecordID = @numGsRecordID,   
		@numStRecordID = @numStRecordID,   
		@numParentRecordID = @numStRecordID  
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_834_InsertBGN - Prod 1, Opt 8 seperate ST/SE Loop', 1, -1, @@ERROR	
	
/*** REF ***/  
EXEC sp_834_InsertREF_TransactionSetPolicyNumber @intEmployersID, @intJobsID,   
	    @intLogLoadID, @intTestMode,   
	    @varREF02 = 'TPA102',   
	    @numIsaRecordID = @numIsaRecordID,   
	    @numGsRecordID = @numGsRecordID,   
	    @numStRecordID = @numStRecordID,   
	    @numParentRecordID = @numStRecordID        
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_834_InsertREF_TransactionSetPolicyNumber - Prod 1, Opt 8 seperate ST/SE Loop', 1, -1, @@ERROR	
	
/*** 1000 A - Sponsor Name   *******************/  
EXEC sp_834_InsertN1_1000A_SponsorName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
		'P5', 			--@varN101, 
		'Brevard County Group 1',	--@varN102, 
		'ZZ', 			--@varN103, 
		'59-6000523', 	--@varN104, 
    	@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_834_InsertN1_1000A_SponsorName - Prod 1, Opt 8 seperate ST/SE Loop', 1, -1, @@ERROR		
    
/******************* 1000 B - Payer Name   *******************/  
EXEC sp_834_InsertN1_1000B_PayerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
		'IN', 			--@varN101, 
		'Health First HMO',  --@varN102, 
		'FI',			--@varN103, 
		'593401737',	--@varN104, 
         @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
 	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_834_InsertN1_1000B_PayerName - Prod 1, Opt 8 seperate ST/SE Loop', 1, -1, @@ERROR		        
 	
/******************* 1000 C - TPA / Broker Name *******************/  
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
		'TV',					--@varN101, 
		'UNUMPROVIDENT CAMPUS',	--@varN102, 
		'FI',					--@varN103, 
		'01-0278678',			--@varN104, 
        @numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID  
 	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_834_InsertN1_1000C_TPABrokerName - Prod 1, Opt 8 seperate ST/SE Loop', 1, -1, @@ERROR		              
      
/************************ SE ************************/  
EXEC sp_834_InsertSE @intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,   
         @varSE02 = @varStID,   
         @numIsaRecordID = @numIsaRecordID,   
         @numGsRecordID = @numGsRecordID,   
         @numStRecordID = @numStRecordID,   
         @numParentRecordID = @numStRecordID--@numGsRecordID  
 	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_834_InsertSE - Prod 1, Opt 8 seperate ST/SE Loop', 1, -1, @@ERROR		                  

UPDATE 	DO
SET  	DO.[StRecordID]   = @numStRecordID,  
     	DO.[ParentRecordID]  = @numStRecordID  
FROM 	DataOut834INS DO
     	INNER JOIN 	DataOutSingleBAFFEmployees EM  
      	ON 	DO.[mapJobsID] 			= EM.[mapJobsID]
      	AND DO.[PersonsMapperID] 	= EM.[PersonsMapperID]
      	INNER JOIN	DataOutSingleBAFFEmployeeCoverage EC
      	ON 	EC.[mapJobsID] 			= EM.[mapJobsID]
      	AND EC.[PersonsMapperID] 	= EM.[PersonsMapperID]
WHERE	DO.[mapJobsID] = @intJobsID  
AND  	EC.ProductsID = 1
AND 	EC.OptionsID = 8
 	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_834_InsertSE - Prod 1, Opt 8 seperate ST/SE Loop', 1, -1, @@ERROR		                  
 	
-- Update GE to 2 if we have added any new ST/SE loops
IF EXISTS (SELECT *
			FROM 	DataOut834INS DO
     			INNER JOIN 	DataOutSingleBAFFEmployees EM  
      			ON 	DO.[mapJobsID] 			= EM.[mapJobsID]
				AND DO.[PersonsMapperID] 	= EM.[PersonsMapperID]
				INNER JOIN	DataOutSingleBAFFEmployeeCoverage EC
				ON 	EC.[mapJobsID] 			= EM.[mapJobsID]
				AND EC.[PersonsMapperID] 	= EM.[PersonsMapperID]
				WHERE	DO.[mapJobsID] = @intJobsID  
				AND  	EC.ProductsID = 1
				AND 	EC.OptionsID = 8
			)
BEGIN
	UPDATE	GE
	SET	GE.[GE01_Number_Of_TS_Included] = '2'
	FROM    DataOut834GE GE
	WHERE	mapJobsID = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update GE01_Number_Of_TS_Included', 1, -1, @@ERROR		                  
END

/************************
	End TD #4671 mods
************************/     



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
