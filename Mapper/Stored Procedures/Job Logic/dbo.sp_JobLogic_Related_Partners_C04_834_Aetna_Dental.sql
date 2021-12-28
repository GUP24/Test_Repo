CREATE PROCEDURE stage.sp_JobLogic_Related_Partners_C04_834_Aetna_Dental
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
			from Related Partners to Aetna Dental

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Hung Bui		08/20/2002

History:	Nathan Johnson		03/10/2004	Created

			Nathan Johnson		04/30/2004	Modified
			Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber
			
			Richard W Collins	09/14/2004	Modified
			Updated ISA08 to '042064683' per TD #1581
			Updated HD04 per CG for Location code = 4 (FPF) or 7 (FPK)
	
			Richard W Collins	09/24/2004	Modified		
			Updated HD04 Logic to not restrict by classID per TD #1581
	
			Nathan Johnson		01/25/2005	Modified
			Changed HD04 logic per TD #3008.
			
			Richard W Collins	03/14/2005	Modified
			Removed the network logic based on Zipcode for HD04 per TD #3485
			
			Richard W Collins	03/16/2006	Modified
			TD #1165 (BAEDI) and ITG #35524
			Set File effective date to ProductPlanStartDate when NY mode = 1
			
			Richard W Collins	04/21/2006	Modified
			TD #1269 (BAEDI) and ITG #36088
			Modified logic in HD04 for Kansas Employee(s)
			
			Richard W Collins	07/31/2006	Modified
			TD #922 (BAEDI) 
			Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 35
SET		@intJobsID 			= 483
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Related_Partners_C04_834_Aetna_Dental]	@intEmployersID, 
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

DECLARE @varCurrentDate			datetime
DECLARE @intNextYearMode	int

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 35
	SET		@intJobsID 			= 483
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Related_Partners_C04_834_Aetna_Dental'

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
										@varISA06 = '13-1898173',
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
										@varGS02 = '13-1898173',
										@varGS03 = 'RELATED', 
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
													@varREF02 = '0812422', 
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

SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

/******************
	Set File effective date to 4-1-06 when NY mode = 1
	TD #1165 (BAEDI) and ITG #35524
******************/
SELECT @intNextYearMode = NextYearMode
FROM	mapJobsPrefs mjp
WHERE	mjp.[mapJobsID] = @intJobsID

IF(@intNextYearMode = 1)
	BEGIN
		SELECT	@varCurrentDate = ProductPlanStartDate
		FROM	camProducts
		WHERE	Employerkey = '2'
	END
	


EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,
											@varDTP01			= '007',
											-- @varDTP03			= '20000101',
											@varDTP03			= @varCurrentDate,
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
										'RELATED PARTNERS', 	--@varN102, 
										'ZZ', 			--@varN103, 
										'133680053', 		--@varN104, 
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
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',			--@varN103, 
														'13-1898173',		--@varN104, 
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


-- Custom Code --------------------------------------------------------
/*
UPDATE HD  --DataOut834HD
SET HD.HD04_Plan_Cvrg_Description = 
        '001+0812422+010+' +       -- ELR# + Control# + Suffix
	CASE                       -- Account Number
	WHEN (BAFFEM.LocationName = 1 AND BAFFEM.OrgField1 IN ('PWF', 'RCP')) THEN
		CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00103' ELSE '00003' END
	WHEN (BAFFEM.LocationName IN(1,2) AND BAFFEM.OrgField1 NOT IN ('PWF', 'RCP')) THEN
		CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00101' ELSE '00001' END
	WHEN (BAFFEM.LocationName = 4) THEN
		CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00102' ELSE '00002' END
	WHEN (BAFFEM.LocationName = 7) THEN
		CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00104' ELSE '00004' END
	ELSE ''
	END
	+ '+' + 
	CASE BAFFEC.OptionsID      -- Plan Number
		WHEN 1 THEN 
		CASE BAFFEM.State 
			WHEN	'AZ'	THEN	'02500'
			WHEN	'CA'	THEN	'01900'
			WHEN	'CO'	THEN	'02800'
			WHEN	'CT'	THEN	'00300'
			WHEN	'FL'	THEN	'00500'
			WHEN	'MA'	THEN	'00700'
			WHEN	'MD'	THEN	'00900'
			WHEN	'MI'	THEN	'01100'
			WHEN	'MO'	THEN	'03000'
			WHEN	'NJ'	THEN	'02100'
			WHEN	'NV'	THEN	'03200'
			WHEN	'OH'	THEN	'01300'
			WHEN	'OK'	THEN	'01500'

			WHEN	'PA'	THEN	'01700'
			WHEN	'TX'	THEN	'02300'
			-- TD #1269
			WHEN	'KS'	THEN	'04300'
					ELSE	'00100' END
        	WHEN 2 THEN
		CASE BAFFEM.State 
			WHEN	'AZ'	THEN	'02600'
			WHEN	'CA'	THEN	'02000'
			WHEN	'CO'	THEN	'02900'
			WHEN	'CT'	THEN	'00400'
			WHEN	'FL'	THEN	'00600'
			WHEN	'MA'	THEN	'00800'
			WHEN	'MD'	THEN	'01000'
			WHEN	'MI'	THEN	'01200'
			WHEN	'MO'	THEN	'03100'
			WHEN	'NJ'	THEN	'02200'
			WHEN	'NV'	THEN	'03300'
			WHEN	'OH'	THEN	'01400'
			WHEN	'OK'	THEN	'01600'
			WHEN	'PA'	THEN	'01800'
			WHEN	'TX'	THEN	'02400'
			-- TD #1269
			WHEN	'KS'	THEN	'04400'
					ELSE	'00200' END
	ELSE ''
	END
	+ '+067'-- +             -- Claim Office
-- Removed per TD #3485
--	ZIP.NetworkID		-- Network
FROM	DataOut834HD HD
	INNER JOIN DataOutSingleBAFFEmployees BAFFEM
		ON HD.mapJobsID = BAFFEM.mapJobsID
		AND HD.SubscriberMapperID = BAFFEM.MapperID
	INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
-- Removed per TD #3485		
--	INNER JOIN carRelatedC04NetworkIDs ZIP
--		ON BAFFEC.OptionsID = ZIP.NetworkType
--		AND BAFFEM.ZipCode = ZIP.ZipCode
WHERE 	HD.mapJobsID = @intJobsID 
AND 	BAFFEC.ProductsID = '2'
AND 	BAFFEC.OptionsID in ('1', '2')

*/



UPDATE HD  --DataOut834HD
SET HD.HD04_Plan_Cvrg_Description = 
        '001+0812422+010+' +       -- ELR# + Control# + Suffix
	CASE
	-- Account Number
	-- TD #2063
	WHEN (BAFFEM.LocationName = 1 AND BAFFEM.OrgField1  ='ARC') THEN
		CASE WHEN BAFFEM.State = 'KS' THEN '00003'
			ELSE
				CASE WHEN (BAFFEM.LocationName IN (1,2) AND BAFFEM.OrgField1 NOT IN ('PWF', 'RCP')) THEN
							CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00101' ELSE '00001' END
						WHEN (BAFFEM.LocationName = 4) THEN
							CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00102' ELSE '00002' END
						WHEN (BAFFEM.LocationName = 7) THEN
					CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00104' ELSE '00004' END
				END
			END
	ELSE 
		CASE 
		-- END TD #2063 Mods
			WHEN (BAFFEM.LocationName = 1 AND BAFFEM.OrgField1 IN ('PWF', 'RCP')) THEN
				CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00103' ELSE '00003' END
			WHEN (BAFFEM.LocationName IN(1,2) AND BAFFEM.OrgField1 NOT IN ('PWF', 'RCP')) THEN
				CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00101' ELSE '00001' END
			WHEN (BAFFEM.LocationName = 4) THEN
				CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00102' ELSE '00002' END
			WHEN (BAFFEM.LocationName = 7) THEN
				CASE WHEN BAFFEM.State IN ('AZ', 'CA', 'NJ', 'TX') THEN '00104' ELSE '00004' END
		
		ELSE ''
		END
	END
	
	+ '+' + 
	CASE BAFFEC.OptionsID      -- Plan Number
		WHEN 1 THEN 
		CASE BAFFEM.State 
			WHEN	'AZ'	THEN	'02500'
			WHEN	'CA'	THEN	'01900'
			WHEN	'CO'	THEN	'02800'
			WHEN	'CT'	THEN	'00300'
			WHEN	'FL'	THEN	'00500'
			WHEN	'MA'	THEN	'00700'
			WHEN	'MD'	THEN	'00900'
			WHEN	'MI'	THEN	'01100'
			WHEN	'MO'	THEN	'03000'
			WHEN	'NJ'	THEN	'02100'
			WHEN	'NV'	THEN	'03200'
			WHEN	'OH'	THEN	'01300'
			WHEN	'OK'	THEN	'01500'
			WHEN	'PA'	THEN	'01700'
			WHEN	'TX'	THEN	'02300'
			-- TD #1269
			WHEN	'KS'	THEN	'04300'
					ELSE	'00100' END
        	WHEN 2 THEN
		CASE BAFFEM.State 
			WHEN	'AZ'	THEN	'02600'
			WHEN	'CA'	THEN	'02000'
			WHEN	'CO'	THEN	'02900'
			WHEN	'CT'	THEN	'00400'
			WHEN	'FL'	THEN	'00600'
			WHEN	'MA'	THEN	'00800'
			WHEN	'MD'	THEN	'01000'
			WHEN	'MI'	THEN	'01200'
			WHEN	'MO'	THEN	'03100'
			WHEN	'NJ'	THEN	'02200'
			WHEN	'NV'	THEN	'03300'
			WHEN	'OH'	THEN	'01400'
			WHEN	'OK'	THEN	'01600'
			WHEN	'PA'	THEN	'01800'
			WHEN	'TX'	THEN	'02400'
			-- TD #1269
			WHEN	'KS'	THEN	'04400'
					ELSE	'00200' END
	ELSE ''
	END
	+ '+067'-- +             -- Claim Office
-- Removed per TD #3485
--	ZIP.NetworkID		-- Network
FROM	DataOut834HD HD
	INNER JOIN DataOutSingleBAFFEmployees BAFFEM
		ON HD.mapJobsID = BAFFEM.mapJobsID
		AND HD.SubscriberMapperID = BAFFEM.MapperID
	INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
-- Removed per TD #3485		
--	INNER JOIN carRelatedC04NetworkIDs ZIP
--		ON BAFFEC.OptionsID = ZIP.NetworkType
--		AND BAFFEM.ZipCode = ZIP.ZipCode
WHERE 	HD.mapJobsID = @intJobsID 
AND 	BAFFEC.ProductsID = '2'
AND 	BAFFEC.OptionsID in ('1', '2')

/* Removed per TD #1581
AND	BAFFEM.ClassID in ('1', '2', '3', '4', '5', '6', '14', '20', '21', 
			 '24', '25', '26', '8', '9', '10', '11', '12', '27')
*/



-----------------------------------------------------------------------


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
