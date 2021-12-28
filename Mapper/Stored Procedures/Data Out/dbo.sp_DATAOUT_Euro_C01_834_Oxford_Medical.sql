create procedure stage.sp_DATAOUT_Euro_C01_834_Oxford_Medical
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	This Proc will do a 834 Pull
			
			sp name and filename will be like 
				sp_DATAOUT_Bombardier_C03_834_Unum_LTC
				
Inputs  :  EmployersID,	JobID
		
Returns :  None

Authors	:  Christopher Richards	10/1/2003

History:   

Christopher Richards	10/1/2003	Created

Nathan Johnson		04/06/2004	Added logic to send the greater of CoverageChangeDate or
					LocationChangeDate for DTP 348, because the Carrier's
					Policy changes while the Campus OptionsID does not.
		
Nathan Johnson		04/30/2004	Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber

Richard W Collins	12/27/2004	Updated per new CG for 2005
					Transaction Set Policy # set to LM01101

Nathan Johnson		01/20/2005	Modified
					Added logic to remove Loop 2310 if NM109='1'.
					
Richard W Collins	02/16/2005	Modified
					Removed Hyphen from TPA/Broker Name per TD#3206 (HIPPA Compliance)
					
Richard W Collins	05/10/2005	Modified
					Per TD#3916 if the PCP Code in NM109 ID Code is equal to '0' or '1' then do not send
					LX / NM1 loop.


Notes:		

Sample:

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

DECLARE	@varCurrentDate			varchar(30)
DECLARE	@varFileEffectiveDate 	varchar(30)

/*
DECLARE	@intEmployersID 	as int, 
		@intJobsID 			as int,
		@intFileLoadLogID	as int,
		@intTestMode		as int,
		@intAuditMode		as int
SELECT	@intEmployersID 	= 24, 
		@intJobsID 			= 357,
		@intFileLoadLogID	= -1,
		@intTestMode		= 0,
		@intAuditMode		= 0
*/

SET NOCOUNT ON

--SET	@varIsaID = '000000001'
EXEC sp_834_GetInterchangeCtrlNumber 	@intEmployersID, 
					@intJobsID, 
					@varIsaID OUTPUT       
SET	@varGsID = '1'
SET	@varStID = '0001'
SET	@varFileEffectiveDate = CONVERT(varchar,GETDATE(),112)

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
										@varISA02 = '', 
										@varISA03 = '00', 
										@varISA04 = '', 
										@varISA05 = '30', 
										@varISA06 = '13-1898173', 
										@varISA07 = '30', 
										@varISA08 = '061118515', 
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
										@varGS03 = '061118515', 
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
	REF Tranaction Set Policy Number
*********************/

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intFileLoadLogID, @intTestMode, 
													@varREF02 = 'LM01101', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						

/******************
	DTP - File Effective Date
******************/

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
											@varDTP01			= '007',
											@varDTP03			= @varFileEffectiveDate,
											@numIsaRecordID = @numIsaRecordID, 
											@numGsRecordID = @numGsRecordID, 
											@numStRecordID = @numStRecordID, 
											@numParentRecordID = @numStRecordID

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 						--@varN101, 
										'EURO RSCG MVBMS PARTNERS',	--@varN102, 
										'ZZ', 						--@varN103, 
										'13-2590823', 				--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'OXFORD HEALTH PLANS', --@varN102, 
										'FI',			--@varN103, 
										'061118515',	--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',					--@varN101, 
														'UNUMPROVIDENT CAMPUS',	--@varN102, 
														'FI',					--@varN103, 
														'131898173',			--@varN104, 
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


/***************
	Clear the temp variable
***************/
UPDATE	DO
SET		REF03_Description = NULL
FROM	DataOut834REF DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 11




-- If subscriber changes Loop 2000 Member Policy Number REF02 due to a location change, 
-- then the Loop 2300 Health Coverage Date DTP 348 should be the coveragechangedate or locationchangedate,
-- whichever is greater. 

UPDATE 	DO
--SET  DTP03_Date_Time_Period = CASE WHEN datediff(dd, BAFFEM.LocationChangeDate, BAFFEC.CoverageChangeDate) > 0
--					THEN CONVERT(VARCHAR(8), CAST(BAFFEC.CoverageChangeDate AS DATETIME), 112)
--					ELSE CONVERT(VARCHAR(8), CAST(BAFFEM.LocationChangeDate AS DATETIME), 112)
--				END
SET  DTP03_Date_Time_Period = CONVERT(VARCHAR, dbo.mapMaxDate(CAST(BAFFEC.CoverageChangeDate AS DATETIME), 
				CAST(BAFFEM.LocationChangeDate AS DATETIME)), 112)
FROM	DataOutSingleBAFFEmployees BAFFEM
	INNER JOIN DataOutSingleBAFFEmployeeCoverage BAFFEC	
		ON BAFFEM.mapJobsID = BAFFEC.mapJobsID
		AND BAFFEM.MapperID = BAFFEC.MapperID
	INNER JOIN DataOut834DTP DO
		ON DO.mapJobsID = BAFFEM.mapJobsID
		AND DO.SubscriberMapperID = BAFFEM.MapperID
WHERE	BAFFEM.mapJobsID = @intJobsID 
AND 	BAFFEC.ProductsID = '1'
AND 	BAFFEC.OptionsID IN ('1','2','5','6')  -- Options 3 and 7 do not change with Loc ChangeDate.
AND 	DTP01_Date_Time_Qualifier = '348'
AND 	mapSegmentID = 48


-- In the 2310 (PCP) Loop, if NM109 = '1' (an invalid value), don't send Loop 2310.

-- UPDATED to include '0' in this logic per TD #3916
UPDATE	LX
SET		IncludeInFile = 97
FROM 	DataOut834LX LX
JOIN 	DataOut834NM1 NM1
		ON 	LX.mapJobsID = NM1.mapJobsID 
		AND LX.MapperID = NM1.MapperID
WHERE 	NM1.mapJobsID = 430
AND 	NM1.mapSegmentID = 53
AND 	rtrim(ltrim(NM1.NM109_ID_Code))  in ('0','1')
AND 	LX.IncludeInFile = 1

UPDATE	NM1
SET		IncludeInFile = 97
FROM 	DataOut834LX LX
JOIN 	DataOut834NM1 NM1
		ON LX.mapJobsID = NM1.mapJobsID 
		AND LX.MapperID = NM1.MapperID
WHERE 	NM1.mapJobsID = 430
AND 	NM1.mapSegmentID = 53
AND 	rtrim(ltrim(NM1.NM109_ID_Code)) in ('0','1')
AND 	NM1.IncludeInFile = 1 



/***************************************/
/*** Update the Reporting Code ***/
/***************************************/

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
