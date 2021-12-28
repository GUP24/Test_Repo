create procedure stage.sp_DATAOUT_Wescom_C02_834_Aetna
				(
				@intEmployersID 	as int, 
				@intJobsID 			as int,
				@intFileLoadLogID	as int,
				@intTestMode		as int,
				@intAuditMode		as int
				)


AS


/******************************************************************
Purpose :   This Proc will do an Aetna Dental ANSI 834 PULL for Wescom

Inputs  :	EmployersID,
			JobID,
			LoadLogID	
			TestModeFlag,
			AuditModeFlag
		
Returns :   None


History	:   Richard W Collins		09/22/2004		Created

Notes:		Richard W Collins		10/7/04			Modified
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
		
Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int

SET 		@intEmployersID		= 63
SET			@intJobsID 			= 535

exec 	sp_DATAOUT_Wescom_C02_834_Aetna @intEmployersID, @intJobsID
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

/*
DECLARE		@intEmployersID 	as int, 
		@intJobsID 		as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT		@intEmployersID 	= 63, 
		@intJobsID 		= 535,
		@intFileLoadLogID	= -1,
		@intTestMode		= 1
*/

SET NOCOUNT ON

EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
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
		

/*************************************************************************
CLEAR MAP ERROR'S TABLE and other DataOut Tables
*************************************************************************/
EXEC sp_br_DeleteTablesForJob	@intEmployersID, 
								@intJobsID


/*******************************
		ISA
*******************************/
EXEC @numIsaRecordID = sp_834_InsertISA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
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
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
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
EXEC @numStRecordID = sp_834_InsertST	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					@varST02 = @varStID, 
					@numIsaRecordID = @numIsaRecordID, 
					@numGsRecordID = @numGsRecordID, 
					@numParentRecordID = @numGsRecordID

/*********************
	BGN
*********************/
EXEC sp_834_InsertBGN	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			@varBGN01 = '00', 
			@varBGN08 = @varBGN08, 
			@intSendTimeCode = 1, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID = @numGsRecordID, 
			@numStRecordID = @numStRecordID, 
			@numParentRecordID = @numStRecordID




/*********************
	BGN
*********************/
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intFileLoadLogID, @intTestMode, 
							@varREF02 = '0878968', 
							@numIsaRecordID = @numIsaRecordID, 
							@numGsRecordID = @numGsRecordID, 
							@numStRecordID = @numStRecordID, 
							@numParentRecordID = @numStRecordID						


/******************
	DTP - File Effective Date
******************/
DECLARE @varCurrentDate DateTime
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
						@varDTP01		= '007',
						-- @varDTP03		= '20000101',
						@varDTP03		= @varCurrentDate,
						@numIsaRecordID 	= @numIsaRecordID, 
						@numGsRecordID 		= @numGsRecordID, 
						@numStRecordID 		= @numStRecordID, 
						@numParentRecordID 	= @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'P5', 			--@varN101, 
					'WESCOM', 		--@varN102, 
					'ZZ', 			--@varN103, 
					'951288265', 		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'IN', 			--@varN101, 
					'AETNA',		--@varN102, 
					'FI',			--@varN103, 
					'953402799',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
					'TV',			--@varN101, 
					'UnumProvident Campus',	--@varN102, 
					'FI',			--@varN103, 
					'010278678',		--@varN104, 
					@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID


/************************************************
	***************************************
		Insert the Dynamic Mapping Group 1
	***************************************
************************************************/
EXEC sp_br_DynamicMapping	@intEmployersID, 
				@intJobsID, 
				@intFileLoadLogID, 
				1


--Conversions
EXEC sp_834_Conversion		@intJobsID

EXEC sp_834_FieldConversion	@intEmployersID, 
				@intJobsID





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
	WHEN (N4.N402_State_Or_Prov_Code IN ('UT', 'OR', 'OK') AND HD.AdditionalInformation In ('1','3')) THEN '00002'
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
AND	HD.mapFileLoadLogID = @intFileLoadLogID	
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
AND	HD.mapFileLoadLogID = @intFileLoadLogID	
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
AND		HD.[mapFileLoadLogID] 	= @intFileLoadLogID	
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
AND	HD.mapFileLoadLogID = @intFileLoadLogID	

UPDATE 	LX
SET	AdditionalInformation = NULL
FROM	DataOut834LX LX
WHERE	LX.mapJobsID = @intJobsID
AND	LX.mapFileLoadLogID = @intFileLoadLogID	

UPDATE 	NM1
SET	AdditionalInformation = NULL
FROM	DataOut834NM1 NM1
WHERE	NM1.mapJobsID = @intJobsID
AND	NM1.mapFileLoadLogID = @intFileLoadLogID	


--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
					@intJobsID,
					@intTestMode,
					@intFileLoadLogID,
					@intAuditMode
							

/************************
	SE
************************/
EXEC sp_834_InsertSE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			@varSE02 	= @varStID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numStRecordID 	= @numStRecordID, 
			@numParentRecordID = @numStRecordID--@numGsRecordID


/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
			@varGE02 	= @varGsID, 
			@numIsaRecordID = @numIsaRecordID, 
			@numGsRecordID 	= @numGsRecordID, 
			@numParentRecordID = @numGsRecordID--@numIsaRecordID


/************************
	IEA
************************/
EXEC sp_834_InsertIEA	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
			@varIEA02 = @varIsaID,
			@numIsaRecordID = @numIsaRecordID


/************************
Update the RecordID's (ParentRecordID)
************************/
EXEC sp_834_Update_Linked_RecordID	@intEmployersID, 
					@intJobsID, 
					8 --8 is the INS Loop

EXEC sp_834_UpdateCountForSE		@intEmployersID, 
					@intJobsID
								





--Archive the data in the Tables
EXEC sp_br_Archive834DataOut		@intJobsID,
					@intTestMode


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
			WHEN 2 THEN 'Invalid NULL for AuditMode'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
