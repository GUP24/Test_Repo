CREATE PROCEDURE stage.sp_JobLogic_Wescom_C02_834_Aetna_Dental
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
			feed from Wescom to Aetna Dental

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None


Author	:   Richard W Collins		09/22/2004		Created

History	:	Richard W Collins		10/7/04			Modified
				Added code to clear AdditionalInformation field in HD segments
				so LX to HD join will function.
			
			Richard W Collins		10/8/2004		Modified
				Added Option #3 to HD04 Logic.
			
			Richard W Collins		12/01/2004		Modified
				Added SQL code which clears AdditionalInformation field for LX and NM1 in case they are 
				populated.
			
			Richard W Collins		12/30/2004		Modified
				Added options to HD04 mapping per TD #2760
				
			Richard W Collins		3/21/2005		Modified
				Fixed HD04 comparison bug by adding ISNULL TD#3563
				
			Richard W Collins		05/26/2005		Modified
				Fixed an HD04 bug with Zip Codes having an extension per TD #4056
				
			Jason Carden			06/02/2005		Modified (TD# 4092)
				1) 1000A, N103, Changed from FI to ZZ
				2) 1000A/1000B/1000C, N104, Removed dash from value
				3) 2310, NM108, Changed from XX to SV (SV was added in the addendum).
														
			Richard W Collins		01/04/2006		Modified (TD #885, BAEDI and ITG #33476)
				Added Options 9 (PPO) and 10, 20 (DMO) to HD04 logic.
				
			Richard W Collins		04/21/2006		Modified (TD #1268, BAEDI and ITG #36088)
				Updated Logic for HD04 per ISD for 2 Plan IDs (00100, 02300)	
				
			Richard W Collins		08/04/2006		Modified (Converted to DP.NET)

			Gopala					08/28/2006		Modified (TD #1580, BAEDI and ITG #40483)
				Updated HD04 logic to include OH and FL per TD.
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 63
SET		@intJobsID 			= 535
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Wescom_C02_834_Aetna_Dental]	@intEmployersID, 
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

	SET 	@intEmployersID		= 63
	SET		@intJobsID 			= 535
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Wescom_C02_834_Aetna_Dental'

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
					@varISA06 = '01-0278678', 
					@varISA07 = '30', 
					@varISA08 = '0878968', 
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
					@varGS02 = '01-0278678', 
					@varGS03 = 'WESCOM', 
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
							@varREF02 = '0878968', 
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
					'WESCOM', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'951288265', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'IN', 			--@varN101, 
					'AETNA',		--@varN102, 
					'FI',			--@varN103, 
					'953402799',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode, 
					'TV',			--@varN101, 
					'UnumProvident Campus',	--@varN102, 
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

/*

	HD04 logic

*/

--
-- Set up AdditionalInformation to hold Account ID
-- AdditionalInformation is stamped with eeClassID from Dynamic Mapping
-- which is used to determine Account ID
--

UPDATE HD  
SET HD.AdditionalInformation = 
	CASE                       -- Account Number
	WHEN (N4.N402_State_Or_Prov_Code IN ('CA', 'AZ', 'TX') AND HD.AdditionalInformation In ('1','3')) THEN '00001'
	WHEN (N4.N402_State_Or_Prov_Code IN ('UT', 'OR', 'OK', 'OH', 'FL') AND HD.AdditionalInformation In ('1','3')) THEN '00002'
	WHEN (N4.N402_State_Or_Prov_Code IN ('CA', 'AZ') AND HD.AdditionalInformation In ('2')) THEN '00005'
	ELSE '00006'
	END
FROM	DataOut834HD HD
	INNER JOIN DataOut834INS INS 
		ON HD.MapperID = INS.MapperID
		AND HD.mapJobsID = INS.mapJobsID
	INNER JOIN DataOut834N4 N4 
		ON N4.MapperID = INS.MapperID
		AND N4.mapJobsID = INS.mapJobsID
WHERE 	HD.mapJobsID = @intJobsID 
AND	N4.mapSegmentID = 18
AND	HD.mapFileLoadLogID = @intLogLoadID	
AND	INS.IsSubScriber = 1



-- Option BAFF Codes in '2','3','5','7','8','10','11','20','98' - DMO
UPDATE HD  
SET HD.HD04_Plan_Cvrg_Description = 
        '001+0878968+011+' +       -- ELR# + Control# + Suffix
	HD.AdditionalInformation + '+' +
	CASE                       -- Account Number
	WHEN N4.N402_State_Or_Prov_Code IN ('CA') AND HD.AdditionalInformation = '00001' And ZIP.NetworkID In ('02056', '02118','02119') THEN '00100'
	-- TD #1268
	WHEN N4.N402_State_Or_Prov_Code IN ('CA') AND HD.AdditionalInformation = '00001' And ZIP.NetworkID In ('02057') THEN '00100'
	WHEN N4.N402_State_Or_Prov_Code IN ('AZ') AND HD.AdditionalInformation = '00001' And ZIP.NetworkID In ('02603') THEN '00300'
	WHEN N4.N402_State_Or_Prov_Code IN ('TX') AND HD.AdditionalInformation = '00001' And ZIP.NetworkID In ('02084') THEN '02000'
	WHEN N4.N402_State_Or_Prov_Code IN ('UT') AND HD.AdditionalInformation = '00002' And ZIP.NetworkID In ('02376') THEN '00500'
	WHEN N4.N402_State_Or_Prov_Code IN ('OR') AND HD.AdditionalInformation = '00002' And ZIP.NetworkID In ('02546') THEN '01800'
	WHEN N4.N402_State_Or_Prov_Code IN ('CA') AND HD.AdditionalInformation = '00005' And ZIP.NetworkID In ('02056', '02057','02118','02119') THEN '00700'
	WHEN N4.N402_State_Or_Prov_Code IN ('AZ') AND HD.AdditionalInformation = '00005' And ZIP.NetworkID In ('02603') THEN '00800'
	WHEN N4.N402_State_Or_Prov_Code IN ('UT') AND HD.AdditionalInformation = '00006' And ZIP.NetworkID In ('02376') THEN '00900'
	--TD #1580 Begin
	WHEN N4.N402_State_Or_Prov_Code IN ('OH') AND HD.AdditionalInformation = '00002' And ZIP.NetworkID In ('02076', '02077', '02078', '02079') THEN '02400'
	WHEN N4.N402_State_Or_Prov_Code IN ('FL') AND HD.AdditionalInformation = '00002' And ZIP.NetworkID In ('02061') THEN '02600'
	--TD #1580 End
	
	END
	+ '+176+' +             -- Claim Office
	ZIP.NetworkID		-- Network
FROM	DataOut834HD HD
	INNER JOIN DataOut834INS INS 
		ON HD.MapperID = INS.MapperID
		AND HD.mapJobsID = INS.mapJobsID
	INNER JOIN DataOut834N4 N4 
		ON N4.MapperID = INS.MapperID
		AND N4.mapJobsID = INS.mapJobsID
	INNER JOIN carWescomC02NetworkIDs ZIP
		-- Added LEFT to pull only 5 digits TD #4056
		ON LEFT(N4.N403_Postal_Code,5) = ZIP.ZipCode
WHERE 	HD.mapJobsID = @intJobsID 
AND	N4.mapSegmentID = 18
AND	HD.mapFileLoadLogID = @intLogLoadID	
AND	HD.OptionBAFFCode in ('2','3','5','7','8','10','11','20','98')
AND	INS.IsSubScriber = 1



-- Option BAFF Codes in ('1','4','6','9','97')  - PPO

UPDATE HD  
SET HD.HD04_Plan_Cvrg_Description = 
        '001+0878968+011+' +       -- ELR# + Control# + Suffix
	HD.AdditionalInformation + '+' +
	CASE                       -- Account Number
	WHEN (N4.N402_State_Or_Prov_Code IN ('CA') AND HD.AdditionalInformation = '00001') THEN '00200'
	WHEN (N4.N402_State_Or_Prov_Code IN ('AZ') AND HD.AdditionalInformation = '00001') THEN '00400'
	WHEN (N4.N402_State_Or_Prov_Code IN ('TX') AND HD.AdditionalInformation = '00001') THEN '02100'
	WHEN (N4.N402_State_Or_Prov_Code IN ('UT') AND HD.AdditionalInformation = '00002') THEN '00600'
	WHEN (N4.N402_State_Or_Prov_Code IN ('OR') AND HD.AdditionalInformation = '00002') THEN '01900'
	-- TD #1268
	WHEN (N4.N402_State_Or_Prov_Code IN ('OK') AND HD.AdditionalInformation = '00002') THEN '02300'
	--TD #1580 Begin
	WHEN (N4.N402_State_Or_Prov_Code IN ('OH') AND HD.AdditionalInformation = '00002') THEN '02500'
	WHEN (N4.N402_State_Or_Prov_Code IN ('FL') AND HD.AdditionalInformation = '00002') THEN '02700'
	--TD #1580 End

	
	END
	+ '+176'          -- Claim Office
FROM	DataOut834HD HD
	INNER JOIN DataOut834INS INS 
		ON HD.MapperID = INS.MapperID
		AND HD.mapJobsID = INS.mapJobsID
	INNER JOIN DataOut834N4 N4 
		ON N4.MapperID = INS.MapperID
		AND N4.mapJobsID = INS.mapJobsID
WHERE 	HD.[mapJobsID] 			= @intJobsID 
AND		N4.[mapSegmentID] 		= 18
AND		HD.[mapFileLoadLogID] 	= @intLogLoadID	
AND		HD.[OptionBAFFCode] 	In ('1','4','6','9','97')
AND		INS.[IsSubScriber] 		= 1




-- Fill in dependents with subscribers HD04 for all options
UPDATE	H2
SET		H2.HD04_Plan_Cvrg_Description = H1.HD04_Plan_Cvrg_Description 
FROM	DataOut834HD H1
		INNER JOIN	DataOut834HD H2 On H1.PersonsMapperID = H2.PersonsMapperID
WHERE	H1.[IsSubScriber] = 1
AND		H2.[IsSubScriber] = 0
AND		H1.[mapJobsID] = @intJobsID
AND		H2.[mapJobsID] = @intJobsID
AND		ISNULL(H1.[HD04_Plan_Cvrg_Description],'') <> ISNULL(H2.[HD04_Plan_Cvrg_Description],'')

-- Clear AdditionalInformation field so HD to LX  parent - child join will function properly.
-- This field was used as a temporary placeholder for intermediate data to resolve HD04
-- Aetna Account info.

UPDATE 	HD
SET	AdditionalInformation = NULL
FROM	DataOut834HD HD
WHERE	HD.mapJobsID = @intJobsID
AND	HD.mapFileLoadLogID = @intLogLoadID	

UPDATE 	LX
SET	AdditionalInformation = NULL
FROM	DataOut834LX LX
WHERE	LX.mapJobsID = @intJobsID
AND	LX.mapFileLoadLogID = @intLogLoadID	

UPDATE 	NM1
SET	AdditionalInformation = NULL
FROM	DataOut834NM1 NM1
WHERE	NM1.mapJobsID = @intJobsID
AND	NM1.mapFileLoadLogID = @intLogLoadID	




SET @varLogMsg = '834 Pre Track Changes Job Logic'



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
