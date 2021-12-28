create procedure stage.sp_DATAOUT_Sapient_C02_834_BCBSMA_Medical
								(
								@intEmployersID 	as int, 
								@intJobsID 		as int,
								@intFileLoadLogID	as int,
								@intTestMode		as int,
								@intAuditMode		as int
								)


AS


/******************************************************************
Purpose :	834 DataOut for Sapient C02 BlueCross BlueShield of Massachusetts-Medical

Inputs  :   	EmployersID
		JobID
		
Returns :   	None

Authors	:	Hung Bui		08/20/2002

History:	Nathan Johnson		03/11/2002	Created

			Nathan Johnson		04/30/2004	Modified
			Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber

			Richard W. Collins	08/16/2004	Modified
			Removed space from the end of the element in Loop 1000C, N104

			Richard W. Collins	08/17/2004	Modified
			Added code to convert coverage level codes E1D to ESP for employees
			with a single spouse dependent

			Nathan Johnson		09/16/2004	Modified
			Added custom code for HD01 and INS03.

			Jason Carden		8/1/2005	Modified TD#4462
			Added code to update DTP03_Date_Time_Period (CoverageBeginDate)
			when HD05_Coverage_Level_Code (CoverageLevelsID) changes
			
			Thuy Bui			11/08/2005	TD #459 Sapient-C02-BCBSMA: CG updated
											- N104 in loop 1000A should be Sapient's Tax ID which is in the CG but not on the file
											- The Transaction Set Policy Number REF (REF*38) is in the CG with a REF02 value of '12384' but not on the file.
											updated to match the CG and send '030' for the existing subscriber when a 
											dependent is added with an '021' code
											

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int

SET @intEmployersID	= 18
SET	@intJobsID = 231

exec 	sp_DATAOUT_Sapient_C02_834_BCBSMA_Medical @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@numIsaRecordID				numeric
DECLARE	@numGsRecordID				numeric
DECLARE	@numStRecordID				numeric
DECLARE	@num1000C				numeric

DECLARE	@varIsaID				varchar(15)
DECLARE	@varGsID				varchar(15)
DECLARE	@varStID				varchar(15)

DECLARE	@varBGN08				varchar(2)

DECLARE	@varCurrentDate			varchar(30)
DECLARE	@varFileEffectiveDate		varchar(30)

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
										@varISA06 = '01-0278678', 
										@varISA07 = '30', 
										@varISA08 = '04-1045815', 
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
										@varGS03 = '04-1045815', 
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
---- We need to add these to the JobRegistry so we can switch them on and off.....
EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
													@intFileLoadLogID, @intTestMode, 
													@varREF02 = '12384', 
													@numIsaRecordID = @numIsaRecordID, 
													@numGsRecordID = @numGsRecordID, 
													@numStRecordID = @numStRecordID, 
													@numParentRecordID = @numStRecordID						


/******************
	DTP - File Effective Date
******************/
/* 
SET @varCurrentDate = CONVERT(varchar, GETDATE(), 112)

EXEC sp_834_InsertDTP_FileEffectiveDate		@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode,
											@varDTP01			= '007',
											-- @varDTP03			= '20000101',
											@varDTP03			= @varCurrentDate,
											@numIsaRecordID 	= @numIsaRecordID, 
											@numGsRecordID 		= @numGsRecordID, 
											@numStRecordID 		= @numStRecordID, 
											@numParentRecordID 	= @numStRecordID
*/

/*******************
	1000 A - Sponsor Name
*******************/
EXEC sp_834_InsertN1_1000A_SponsorName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'P5', 			--@varN101, 
										'Sapient', 		--@varN102, 
										'ZZ', 			--@varN103, 
										-- '12384', 		--@varN104, 
										'043130648', 		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

										
/*******************
	1000 B - Payer Name
*******************/
EXEC sp_834_InsertN1_1000B_PayerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
										'IN', 			--@varN101, 
										'BCBS of MA',		--@varN102, 
										'FI',			--@varN103, 
										'999999999',		--@varN104, 
										@numIsaRecordID, @numGsRecordID, @numStRecordID, @numStRecordID

/*******************
	1000 C - TPA / Broker Name
*******************/
EXEC @num1000C = sp_834_InsertN1_1000C_TPABrokerName	@intEmployersID, @intJobsID, @intFileLoadLogID, @intTestMode, 
														'TV',				--@varN101, 
														'UnumProvident Campus',		--@varN102, 
														'FI',				--@varN103, 
														'01-0278678',			--@varN104, 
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

	Jason Carden	8/1/2005
	Added code to update DTP03_Date_Time_Period (CoverageBeginDate)
	when HD05_Coverage_Level_Code (CoverageLevelsID) changes
	
*/

-- Employee

UPDATE DODTP
SET DTP03_Date_Time_Period = convert(varchar, cast(BAFFEC.CoverageChangeDate as datetime), 112)
from DataOut834HD DOHD
inner join ArchiveDataOut834HD ADOHD ON DOHD.mapJobsID = ADOHD.mapJobsID
		AND DOHD.mapperID = ADOHD.mapperID
		AND ISNULL(DOHD.HD05_Coverage_Level_Code,'') != ISNULL(ADOHD.HD05_Coverage_Level_Code,'')
inner join DataOutSingleBAFFEmployeeCoverage BAFFEC ON DOHD.mapJobsID = BAFFEC.mapJobsID
		AND DOHD.mapperID = BAFFEC.mapperID
		AND BAFFEC.ProductsID = '1'
inner join DataOut834DTP DODTP ON DODTP.mapJobsID = BAFFEC.mapJobsID
		AND DODTP.mapperID = BAFFEC.mapperID
		AND DODTP.DTP01_Date_Time_Qualifier = '348'
WHERE DOHD.mapJobsID = 487


-- Dependent

UPDATE DODTP
SET DTP03_Date_Time_Period = convert(varchar, cast(BAFFDC.CoverageChangeDate as datetime), 112)
from DataOut834HD DOHD
inner join ArchiveDataOut834HD ADOHD ON DOHD.mapJobsID = ADOHD.mapJobsID
		AND DOHD.DependentsMapperID = ADOHD.DependentsMapperID
		AND ISNULL(DOHD.HD05_Coverage_Level_Code,'') != ISNULL(ADOHD.HD05_Coverage_Level_Code,'')
inner join DataOutSingleBAFFDependentCoverage BAFFDC ON DOHD.mapJobsID = BAFFDC.mapJobsID
		AND DOHD.DependentsMapperID = BAFFDC.DependentsMapperID
		AND BAFFDC.ProductsID = '1'	
inner join DataOut834DTP DODTP ON DODTP.mapJobsID = BAFFDC.mapJobsID
		AND DODTP.DependentsMapperID = BAFFDC.DependentsMapperID
		AND DODTP.DTP01_Date_Time_Qualifier = '348'
WHERE DOHD.mapJobsID = 487


/*

	Richard W. Collins	08/17/2004
	Added code to update E1D coverage levels
	for all Subscribers with a single dependent
	having the DependentRelationID = 2
	
	The DependentRelationID is stamped into the 
	AdditionalInformation field on the INS record 
	from Mapper's Dynamic Mapping
*/

UPDATE 	DataOut834HD
SET 	HD05_Coverage_Level_Code = 'ESP'
WHERE 	PersonsMapperID In 
(
	SELECT 	PersonsMapperID FROM DataOut834INS 
	WHERE 	PersonsMapperID In 
	(
		SELECT 	PersonsMapperID FROM DataOut834HD 
		WHERE	
			HD05_Coverage_Level_Code = 'E1D'
		AND	mapJobsID = @intJobsID
		AND	mapFileLoadLogID = @intFileLoadLogID
	)
	AND	IsSubScriber = 0
	AND 	AdditionalInformation = '2'
)
and 	IsSubScriber = 1


--Track Changes
EXEC sp_TrackChanges_834_Standard	@intEmployersID, 
									@intJobsID,
									@intTestMode,
									@intFileLoadLogID,
									@intAuditMode
							

-- Custom updates for HD01 and INS03
update	HD
set 	HD01_Maintenance_Type_Code = 	
			case 	
				IsNull(
						case 
							when DTP349.[DTP03_Date_Time_Period] is not null then 'T' else null 
						end, 
						IsNull(HD.[ActionFlag], '')
						)
				when 'N' then '021' 
				when 'T' then '024' 
				else '030' 
			end
from 	DataOut834HD HD
		left outer join DataOut834DTP DTP349	on 	HD.mapJobsID 						= 	DTP349.mapJobsID
												and HD.MapperID 						= 	DTP349.MapperID
												and DTP349.DTP01_Date_Time_Qualifier 	= 	'349'
where 	HD.mapJobsID 		= 	@intJobsID
and 	HD.IncludeInFile 	= 	1


/************************
		TD #459
		updated to match the CG and send '030' for the existing subscriber when a dependent is added with an '021' code
************************/
/*
update	INS
set		INS03_Maintenance_Type_Code = HD.HD01_Maintenance_Type_Code
from 	DataOut834INS INS
		join 	DataOut834HD HD	on 	INS.mapJobsID 	= 	HD.mapJobsID
								and INS.MapperID 	= 	HD.MapperID
where 	INS.mapJobsID = @intJobsID
and 	INS.IncludeInFile = 1
*/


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
