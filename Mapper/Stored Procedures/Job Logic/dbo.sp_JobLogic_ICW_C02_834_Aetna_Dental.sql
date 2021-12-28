CREATE PROCEDURE [Stage].[sp_JobLogic_ICW_C02_834_Aetna_Dental]
	(  
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges  	as int  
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

Authors	:	Thuy Bui		06/30/2006

History:	
			Nathan Johnson		04/30/2004	Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber

			Richard Collins		06/14/2004	Several changes made:
											1.  Changed Payer element N104 to remove dash from value
											2.  Added leading zeros to HD04 Account and plan # per
														Client services.
											3.  Updated logic for DTP348 to use dates no later than
												1/1/2003 for coverage begin date.

			Richard Collins		7/20/2004	Changed INS07 from '30' to 'ZZ' per Client Services.

			Richard Collins		08/31/2004	Used a different Where clause for the HD04 logic and moved the
											code past the Parent Record ID linkage.  Previous version missed updating
											terminations added back.

			Richard Collins		09/15/2004	Updated HD04 logic to update subscribers only and then copy subscriber HD04 to
											dependent HD04 per TD #976

			Richard Collins		09/17/2004	Added code to seperate HD04 logic by Option Code per TD #976\

			Richard Collins		09/20/2004	Corrected logic in HD04 to include AL in case statement.

			Richard Collins		10/04/2004	Corrected placement of HD04 logic to be performed prior to track changes.

			Richard Collins		01/07/2005	Per TD#2771, Added code to update DTP349 to DTP348 when DTP349 < DTP348

			Nathan Johnson		01/25/2005	Changed placement of (1) custom HD04 Conversions and (2) custom DTP*348
											logic for terms; moved them to before TrackChanges.

			Richard W Collins	03/18/2005	Fixed bug in HD04 logic which copies this value from the subscriber to the dependent

			Thuy Bui			05/02/2006	TD #1279
											Eric Vaughn <evaughn>, 5/2/2006:  
											This change requires new HD04 structure for Hawaii which has been added to 
											the CG.  Please add the 2 new plans and pull a new file which should then 
											have the correct Plan ID and Network ID.  I've entered a test case (223029) 
											since there was no one on RT with the DMO option.  Please pull a file from 
											DEV->RT after this change is made.  Thanks!		
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 25
SET		@intJobsID 			= 489
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0

EXEC 	[dbo].[sp_JobLogic_ICW_C02_834_Aetna_Dental]	@intEmployersID, 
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
	SET		@intJobsID 			= 489
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_ICW_C02_834_Aetna_Dental'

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
										@varISA07 = 'ZZ', 
										@varISA08 = '01-0278678', 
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
										@varGS03 = 'ICW', 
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


EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		


/*********************
	REF
*********************/
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intLogLoadID, @intTestMode, 
													@varREF02 = '0878967+  +', 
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
										'P5', 					--@varN101, 
										'ICW', 	--@varN102, 
										'ZZ', 					--@varN103, 
										'952890041', 				--@varN104, 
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
														'TV',				--@varN101, 
														'UNUMPROVIDENT CAMPUS',		--@varN102, 
														'FI',				--@varN103, 
														'010278678',			--@varN104, 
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

/***** Custom Conversion for HD04 *********/
-- Option #1 
UPDATE 	HD  --DataOut834HD
SET 	HD04_Plan_Cvrg_Description = 
        	'001+0878967+010+' +       -- ELR# + Control# + Suffix
			CASE                       -- Account Number
				WHEN (N4.N402_State_Or_Prov_Code IN ('CA', 'AZ', 'TX')) THEN '00001'
				ELSE '00002'
			END
			+ '+' + 
			CASE N4.N402_State_Or_Prov_Code 
				WHEN	'AL'	THEN	'00040'
				WHEN 	'AR' 	THEN 	'00800'
				WHEN 	'AZ' 	THEN 	'00300'
				WHEN 	'CA' 	THEN 	'00100'
				WHEN 	'CO' 	THEN 	'01100'
				WHEN 	'FL' 	THEN 	'01300'
				WHEN 	'GA' 	THEN 	'01500'
				WHEN 	'HI' 	THEN 	'04200'
				WHEN 	'ID' 	THEN 	'01700'
				WHEN 	'IL' 	THEN 	'01900'
				WHEN 	'IN' 	THEN 	'02100'
				WHEN 	'MS' 	THEN 	'02300'
				WHEN 	'NE' 	THEN 	'02500'
				WHEN 	'NV' 	THEN 	'02700'
				WHEN 	'NY' 	THEN 	'03000'
				WHEN 	'OR' 	THEN 	'03200'
				WHEN 	'TN' 	THEN 	'03800'
				WHEN 	'TX' 	THEN 	'00600'
				WHEN 	'UT' 	THEN 	'03400'
				WHEN 	'WA' 	THEN 	'03600' 
			END
			+ '+176+' +             -- Claim Office
			ZIP.NetworkID		-- Network
FROM	DataOut834HD HD
		INNER JOIN DataOut834INS INS		ON 	HD.MapperID 		= INS.MapperID
											AND HD.mapJobsID 		= INS.mapJobsID
											-- New condition, only update subscribers
											AND	INS.IsSubScriber 	= 1
		INNER JOIN DataOut834N4 N4 			ON 	N4.MapperID 		= INS.MapperID
											AND N4.mapJobsID 		= INS.mapJobsID
		INNER JOIN carICWC02NetworkIDs ZIP	ON 	N4.N403_Postal_Code = ZIP.ZipCode
											AND	N4.mapSegmentID 	= 18
WHERE 	HD.mapJobsID = @intJobsID 
AND		HD.mapFileLoadLogID = @intLogLoadID	
AND		HD.OptionBAFFCode = '1'


--Option #2 (OMIT Network ID #)
UPDATE 	HD  --DataOut834HD
SET 	HD.HD04_Plan_Cvrg_Description = 
        	'001+0878967+010+' +       -- ELR# + Control# + Suffix
			CASE                       -- Account Number
				WHEN (N4.N402_State_Or_Prov_Code IN ('CA', 'AZ', 'TX')) THEN '00001'
				ELSE '00002'
			END
			+ '+' + 
			CASE N4.N402_State_Or_Prov_Code 
				WHEN	'AL'	THEN	'00041'
				WHEN 	'AR' 	THEN 	'00900'
				WHEN 	'AZ' 	THEN 	'00400'
				WHEN 	'CA' 	THEN 	'00200'
				WHEN 	'CO' 	THEN 	'01200'
				WHEN 	'FL' 	THEN 	'01400'
				WHEN 	'GA' 	THEN 	'01600'
				WHEN 	'HI' 	THEN 	'04300'
				WHEN 	'ID' 	THEN 	'01800'
				WHEN 	'IL' 	THEN 	'02000'
				WHEN 	'IN' 	THEN 	'02200'
				WHEN 	'MS' 	THEN 	'02400'
				WHEN 	'NE' 	THEN 	'02600'
				WHEN 	'NV' 	THEN 	'02800'
				WHEN 	'NY' 	THEN 	'03100'
				WHEN 	'OR' 	THEN 	'03300'
				WHEN 	'TN' 	THEN 	'03900'
				WHEN 	'TX' 	THEN 	'00700'
				WHEN 	'UT' 	THEN 	'03500'
				WHEN 	'WA' 	THEN 	'03700' 
			ELSE ''
			END
			+ '+176+'             -- Claim Office
FROM	DataOut834HD HD
		INNER JOIN DataOut834INS INS	ON 	HD.MapperID = INS.MapperID
										AND HD.mapJobsID = INS.mapJobsID
										-- New condition, only update subscribers
										AND	INS.IsSubScriber = 1
		INNER JOIN DataOut834N4 N4 		ON 	N4.MapperID = INS.MapperID
										AND N4.mapJobsID = INS.mapJobsID
										AND	N4.mapSegmentID = 18
WHERE 	HD.mapJobsID = @intJobsID 
AND		HD.mapFileLoadLogID = @intLogLoadID	
AND		HD.OptionBAFFCode = '2'


-- Fill in dependents with subscribers HD04 for both options 1 and 2
UPDATE	H2
SET		H2.HD04_Plan_Cvrg_Description = H1.HD04_Plan_Cvrg_Description 
FROM	DataOut834HD H1
		INNER JOIN	DataOut834HD H2 On H1.PersonsMapperID = H2.PersonsMapperID
WHERE	H1.IsSubScriber = 1
AND		H2.IsSubScriber = 0
AND		H1.mapJobsID = @intJobsID
AND		H2.mapJobsID = @intJobsID
-- Added IsNull per TD #3550
AND		ISNULL(H1.HD04_Plan_Cvrg_Description,'') <> ISNULL(H2.HD04_Plan_Cvrg_Description,'')


-- Set DTP349 to DTP348 when DTP349 < DTP348
-- This should only affect ee's that are termed, and their
-- current coverage record is included in Dynamic Mapping.
-- TrackChanges 2300 will handle any add-backs.
UPDATE	DO349
SET		DTP03_Date_Time_Period = DO348.DTP03_Date_Time_Period
FROM	DataOut834DTP DO348
		INNER JOIN	DataOut834DTP DO349	ON 	DO348.mapJobsID = DO349.mapJobsID
										AND DO348.MapperID = DO349.MapperID
WHERE	DO348.mapJobsID = @intJobsID
AND		DO348.DTP01_Date_Time_Qualifier = '348'
AND		DO349.DTP01_Date_Time_Qualifier = '349'
AND		cast(DO348.DTP03_Date_Time_Period as datetime) > cast(DO349.DTP03_Date_Time_Period as datetime)
AND		DO348.DTP03_Date_Time_Period Is Not NULL
AND		DO349.DTP03_Date_Time_Period Is Not NULL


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
