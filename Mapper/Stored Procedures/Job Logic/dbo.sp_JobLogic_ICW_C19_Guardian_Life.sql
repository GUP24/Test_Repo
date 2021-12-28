CREATE PROCEDURE [STAGE].[sp_JobLogic_ICW_C19_Guardian_Life]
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
			feed from ICW to Guardian for the Life product

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		02/05/2007	TD #2123 and ITG #48162

History:	Bobby viall				08/07/2008	TD #3083
										Changed Transaction Policy Number

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 1011
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 1
SET		@intTrackChanges	= 1


EXEC 	[dbo].[sp_JobLogic_ICW_C19_Guardian_Life]	@intEmployersID, 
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

	SET 	@intEmployersID		= 25
	SET		@intJobsID 			= 1011
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 1
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C19_Guardian_Life'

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
					@varISA08 = '135123390', 
					@varISA11 = 'U', 
					@varISA12 = '00401', 
					@varISA13 = @varIsaID, 
					@varISA14 = '1', 
					@varISA16 = '>'



/************************
	GS
************************/
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					@varGS01 = 'BE', 
					@varGS02 = '010278678', 
					@varGS03 = '135123390', 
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
	BGN
*********************/
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intLogLoadID, @intTestMode, 
							@varREF02 = '00419555', 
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
					'American Assets', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'952493347', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					
	
									
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'IN', 			--@varN101, 
					'Guardian',	--@varN102, 
					'FI',			--@varN103, 
					'135123390',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID
					

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'TV',			--@varN101, 
					'UNUMPROVIDENT CAMPUS',	--@varN102, 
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



/*************************************************************************
	REF02 (ZZ) Logic
*************************************************************************/


SET @varLogMsg = '834 Pre Track Changes Job Logic - REF02 Salary between 0 and $14,999'


UPDATE	REF
SET		REF02_Reference_Ident = CASE
									WHEN REF.[REF02_Reference_Ident] in ('1','2') THEN '0001'
									WHEN REF.[REF02_Reference_Ident] in ('4','5') THEN '0005'
								END
FROM	DataOut834REF REF
		INNER JOIN DataOutBAFFEmployees DO
			ON	DO.[mapJobsID]	=	REF.[mapJobsID]
			AND DO.[MapperID]	=	REF.[MapperID]
WHERE	REF.[mapJobsID]  = @intJobsID
AND		REF.[REF01_Reference_Ident_Qual] = 'ZZ'
AND		REF.[mapSegmentID] = 12
AND		CAST(DO.[Salary1Value] as float) >= 0.00
AND 	CAST(DO.[Salary1Value] as float) <= 14999.99
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




SET @varLogMsg = '834 Pre Track Changes Job Logic - REF02 Salary between $15,000 and $29,999'


UPDATE	REF
SET		REF02_Reference_Ident = CASE
									WHEN REF.[REF02_Reference_Ident] in ('1','2') THEN '0002'
									WHEN REF.[REF02_Reference_Ident] in ('4','5') THEN '0006'
								END
FROM	DataOut834REF REF
		INNER JOIN DataOutBAFFEmployees DO
			ON	DO.[mapJobsID]	=	REF.[mapJobsID]
			AND DO.[MapperID]	=	REF.[MapperID]
WHERE	REF.[mapJobsID]  = @intJobsID
AND		REF.[REF01_Reference_Ident_Qual] = 'ZZ'
AND		REF.[mapSegmentID] = 12
AND		CAST(DO.[Salary1Value] as float) >= 15000
AND 	CAST(DO.[Salary1Value] as float) <= 29999.99
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



SET @varLogMsg = '834 Pre Track Changes Job Logic - REF02 Salary between $30,000 and $49,999'


UPDATE	REF
SET		REF02_Reference_Ident = CASE
									WHEN REF.[REF02_Reference_Ident] in ('1','2') THEN '0003'
									WHEN REF.[REF02_Reference_Ident] in ('4','5') THEN '0007'
								END	
FROM	DataOut834REF REF
		INNER JOIN DataOutBAFFEmployees DO
			ON	DO.[mapJobsID]	=	REF.[mapJobsID]
			AND DO.[MapperID]	=	REF.[MapperID]
WHERE	REF.[mapJobsID]  = @intJobsID
AND		REF.[REF01_Reference_Ident_Qual] = 'ZZ'
AND		REF.[mapSegmentID] = 12
AND		CAST(DO.[Salary1Value] as float) >= 30000
AND 	CAST(DO.[Salary1Value] as float) <= 49999.99
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	



SET @varLogMsg = '834 Pre Track Changes Job Logic - REF02 Salary greater than or equal to $50,000'


UPDATE	REF
SET		REF02_Reference_Ident = CASE
									WHEN REF.[REF02_Reference_Ident] in ('1','2') THEN '0004'
									WHEN REF.[REF02_Reference_Ident] in ('4','5') THEN '0008'
								END
FROM	DataOut834REF REF
		INNER JOIN DataOutBAFFEmployees DO
			ON	DO.[mapJobsID]	=	REF.[mapJobsID]
			AND DO.[MapperID]	=	REF.[MapperID]
WHERE	REF.[mapJobsID]  = @intJobsID
AND		REF.[REF01_Reference_Ident_Qual] = 'ZZ'
AND		REF.[mapSegmentID] = 12
AND		CAST(DO.[Salary1Value] as float) >= 50000
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	REF02 (ZZ) Dependents
*************************************************************************/
SET @varLogMsg = '834 Pre Track Changes Job Logic - REF02 (ZZ) Dependents'


UPDATE	DEP
SET		REF02_Reference_Ident = SUB.[REF02_Reference_Ident]
FROM	DataOut834REF SUB
		INNER JOIN DataOut834REF DEP
			ON	SUB.[mapJobsID]						=	DEP.[mapJobsID]
			AND SUB.[PersonsID]						=	DEP.[PersonsID]
			AND	SUB.[REF01_Reference_Ident_Qual] 	= 	DEP.[REF01_Reference_Ident_Qual]
			AND SUB.[mapSegmentID] 					= 	DEP.[mapSegmentID]
WHERE	SUB.[mapJobsID]  = @intJobsID
AND		SUB.[REF01_Reference_Ident_Qual] = 'ZZ'
AND		SUB.[mapSegmentID] = 12
AND		SUB.[IsSubscriber] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	



/*************************************************************************
	ICM04 Logic
*************************************************************************/


SET @varLogMsg = '834 Pre Track Changes Job Logic - ICM04 Logic'


UPDATE	ICM
SET		ICM04_Location_Identifier = DO.[OrgDate1]
FROM	DataOut834ICM ICM
		INNER JOIN DataOutBAFFEmployees DO
			ON	DO.[mapJobsID]	=	ICM.[mapJobsID]
			AND DO.[MapperID]	=	ICM.[MapperID]
WHERE	ICM.[mapJobsID]  = @intJobsID
AND		ICM.[mapSegmentID] = 20
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOut834ICM', 'ICM04_Location_Identifier',	112, 	0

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


SET @varLogMsg = '834 Post Track Changes Job Logic - Loop 2000 Member ID REF03'

UPDATE	DO
SET		REF03_Description = dbo.mapMaxDate(BAFFEM.[ClassDate], BAFFEM.[OrgDate1])
FROM	DataOut834REF DO
		LEFT JOIN ArchiveDataOut834REF ADO
			ON 	DO.[mapJobsID]		=	ADO.[mapJobsID]
			AND	DO.[MapperID]		=	ADO.[MapperID]
			AND	DO.[mapSegmentID] 	=	ADO.[mapSegmentID]
			AND DO.[REF01_Reference_Ident_Qual]		= 	ADO.[REF01_Reference_Ident_Qual]
		INNER JOIN DataOutBAFFEmployees BAFFEM
			ON	BAFFEM.[mapJobsID]	=	DO.[mapJobsID]
			AND BAFFEM.[MapperID]	=	DO.[MapperID]
/*			
		INNER JOIN PersonSalaryValue50 PSV
			ON	PSV.[mapJobsID] = 	DO.[mapJobsID]
			AND PSV.[PersonsID] = 	DO.[PersonsID]
*/
WHERE	DO.[mapJobsID]  = @intJobsID
AND		DO.[mapSegmentID] = 12
AND		DO.[REF01_Reference_Ident_Qual] = 'ZZ'
AND		
	(
		ISNULL(DO.[REF02_Reference_Ident],'') != ISNULL(ADO.[REF02_Reference_Ident],'')
			OR
		ISNULL(ADO.[REF02_Reference_Ident],'') = ''
	)

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOut834REF', 'REF03_Description',	112, 	0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	REF02 (ZZ) Dependents
*************************************************************************/
SET @varLogMsg = '834 Post Track Changes Job Logic - Copy REF03(ZZ) Description to Dependent'


UPDATE	DEP
SET		REF03_Description = SUB.[REF03_Description]
FROM	DataOut834REF SUB
		INNER JOIN DataOut834REF DEP
			ON	SUB.[mapJobsID]						=	DEP.[mapJobsID]
			AND SUB.[PersonsID]						=	DEP.[PersonsID]
			AND	SUB.[REF01_Reference_Ident_Qual] 	= 	DEP.[REF01_Reference_Ident_Qual]
			AND SUB.[mapSegmentID] 					= 	DEP.[mapSegmentID]
WHERE	SUB.[mapJobsID]  = @intJobsID
AND		SUB.[REF01_Reference_Ident_Qual] = 'ZZ'
AND		SUB.[mapSegmentID] = 12
AND		SUB.[IsSubscriber] = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	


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