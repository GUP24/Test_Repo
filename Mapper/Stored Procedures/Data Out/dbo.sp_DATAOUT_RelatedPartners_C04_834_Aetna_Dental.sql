create procedure stage.sp_DATAOUT_RelatedPartners_C04_834_Aetna_Dental
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	834 DataOut for Related Partners --> Aetna (Dental)

Inputs  :   EmployersID
			JobID
		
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
			
			
		

				
Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 18
SET	@intJobsID = 231

exec 	sp_DATAOUT_RelatedPartners_C04_834_Aetna_Dental @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varCurrentDate			datetime

DECLARE	@numIsaRecordID			numeric
DECLARE	@numGsRecordID			numeric
DECLARE	@numStRecordID			numeric
DECLARE	@num1000C			numeric

DECLARE	@varIsaID			varchar(15)
DECLARE	@varGsID			varchar(15)
DECLARE	@varStID			varchar(15)
DECLARE @intNextYearMode	int
DECLARE	@varBGN08			varchar(2)

/*
DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int
SELECT	@intEmployersID 	= 24, 
		@intJobsID 			= 357,
		@intFileLoadLogID	= -1,
		@intTestMode		= 1
*/

SET NOCOUNT ON



--SET	@varIsaID = '000000001'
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
EXEC @numGsRecordID = sp_834_InsertGS	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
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
													@varREF02 = '0812422', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						


/******************
	DTP - File Effective Date
******************/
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
	

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
											@varDTP01			= '007',
											-- @varDTP03			= '20000101',
											@varDTP03			= @varCurrentDate,
											@numIsaRecordID 	= @numIsaRecordID, 
											@numGsRecordID 		= @numGsRecordID, 
											@numStRecordID 		= @numStRecordID, 
											@numParentRecordID 	= @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'RELATED PARTNERS', 	--@varN102, 
										'ZZ', 			--@varN103, 
										'133680053', 		--@varN104, 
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
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',			--@varN103, 
														'13-1898173',		--@varN104, 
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


-- Custom Code --------------------------------------------------------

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


/* Removed per TD #1581
AND	BAFFEM.ClassID in ('1', '2', '3', '4', '5', '6', '14', '20', '21', 
			 '24', '25', '26', '8', '9', '10', '11', '12', '27')
*/



-----------------------------------------------------------------------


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
						@varSE02 = @varStID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
						@numStRecordID = @numStRecordID, 
						@numParentRecordID = @numStRecordID--@numGsRecordID

/************************
	GE
************************/
EXEC sp_834_InsertGE	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
						@varGE02 = @varGsID, 
						@numIsaRecordID = @numIsaRecordID, 
						@numGsRecordID = @numGsRecordID, 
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
