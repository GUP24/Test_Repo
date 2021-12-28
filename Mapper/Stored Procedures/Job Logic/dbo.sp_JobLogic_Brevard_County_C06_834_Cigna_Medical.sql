create procedure stage.sp_JobLogic_Brevard_County_C06_834_Cigna_Medical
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

Authors	:	Christopher Richards	10/1/2003

History:	Christopher Richards	10/1/2003	Created

			Nathan Johnson			04/30/2004	Modified
			Changed @varIsaID to use sp_834_GetInterchangeCtrlNumber
			
			Richard W Collins		06/27/2006	Modified
			Converted to DP.NET

			Bobby Viall			06/15/2007	Modified
				TD # 2360	Split Dependent Coverage
				
			Bobby Viall			07/11/2007	Modified
				TD # 2397	Fixed Split Dependent Coverage
				
			Bobby Viall			07/19/2007	Modified
				TD # 2421	More logic for the HD05 ECH qualifier
				
			Gopala				08/08/2007	Modified
				TD # 2397	Modified HD05 map logic to use JOINS
				
			Gopala				09/11/2007	Modified
				TD # 2397	Added additional mapping (add from Archive when all mapping fails)
				
			Gopala				04/01/2008	Modified
				TD # 2926	Added additional mapping (ignore coverage end dates for HD05 that
							didn't get mapped in the first pass.
			

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 43
SET		@intJobsID 			= 434
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Brevard_County_C06_834_Cigna_Medical]	@intEmployersID, 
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
	SET		@intJobsID 			= 434
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/
DECLARE	@varGS03				varchar(60)

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Brevard_County_C06_834_Cigna_Medical'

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
										@varISA06 = '01-0278678', 
										@varISA07 = '20', 
										@varISA08 = '029053964',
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
										@varGS03 = '029053964', 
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
/*
SET @varLogMsg = '834 Transaction Set Policy'	

EXEC sp_834_InsertREF_TransactionSetPolicyNumber	@intEmployersID, @intJobsID, 
							@intLogLoadID, @intTestMode, 
							@varREF02 = '000000000000PM056110001', 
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


*/													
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
										'CIGNA',      		--@varN102, 
										'FI',			--@varN103, 
										'06-0300070',	--@varN104, 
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
/*************************************************************************
	TD # 2360 & 2397 & 2421
		HD05_Coverage_Level_Code = 'EMP' 
						(EECoverageLevelID = 1) is handled within MCC - All 834 Conversion		
		HD05_Coverage_Level_Code = 'ECH' - Employee and Children 
						(eeCoverageLevelID = 26 AND eeDependentRelationID != 2)
							OR
						(eeCoverageLevelID = 53 AND eeDependentRelationID != 2)
		HD05_Coverage_Level_Code = 'ESP' - Employee and Spouse 
						(eeCoverageLevelID = 53 AND eeDependentRelationID = 2)		
		HD05_Coverage_Level_Code = 'FAM' - Family
						(eeCoverageLevelID = 26 OR 53, AND eeDependentRelationID = 2 AND 1)
							OR
						(eeCoverageLevelID = 26 OR 53, AND eeDependentRelationID = 2 AND 25)
							OR
						(eeCoverageLevelID = 26 OR 53, AND eeDependentRelationID = 2 AND 97)
*************************************************************************/

-- ECH (EE and dependents other than spouse)
UPDATE HDE
SET		HD05_Coverage_Level_Code = 'ECH'
FROM	DataOut834HD HDe
INNER JOIN DataOutBAFFDependents BAFFDEc
	ON		HDe.mapJobsID = BAFFDEc.mapJobsID
	AND		HDe.PersonsMapperID = BAFFDEc.PersonsMapperID
	AND		BAFFDEc.DependentRelationID IN ('1','25','97')
	AND 	BAFFDEc.ErrorFlag IS NULL
INNER JOIN DataOutBAFFDependentCoverage BAFFDCc
	ON		BAFFDEc.mapJobsID = BAFFDCc.mapJobsID
	AND		BAFFDEc.PersonsMapperID = BAFFDCc.PersonsMapperID
	AND		BAFFDEc.DependentsMapperID = BAFFDCc.DependentsMapperID
	AND 	BAFFDCc.ProductsID = 1
	AND 	BAFFDCc.OptionsID IN ('3','4')
	AND 	BAFFDCc.CoverageEndDate IS NULL
	AND 	BAFFDCc.ErrorFlag IS NULL 
LEFT JOIN DataOutBAFFDependents BAFFDEs
	ON		HDe.mapJobsID = BAFFDEs.mapJobsID
	AND		HDe.PersonsMapperID = BAFFDEs.PersonsMapperID
	AND		BAFFDEs.DependentRelationID = 2
	AND 	BAFFDEs.ErrorFlag IS NULL
LEFT JOIN DataOutBAFFDependentCoverage BAFFDCs
	ON		BAFFDEs.mapJobsID = BAFFDCs.mapJobsID
	AND		BAFFDEs.PersonsMapperID = BAFFDCs.PersonsMapperID
	AND		BAFFDEs.DependentsMapperID = BAFFDCs.DependentsMapperID
	AND 	BAFFDCs.ProductsID = 1
	AND 	BAFFDCs.OptionsID IN ('3','4')
	AND 	BAFFDCs.CoverageEndDate IS NULL
	AND 	BAFFDCs.ErrorFlag IS NULL
WHERE	HDe.mapJobsID = @intJobsID
	AND 	HDe.IsSubscriber = 1
	AND		HDe.IncludeInFile = 1
	AND 	HDe.CoverageLevelBAFFCode IN ('26','53')
	AND		BAFFDCs.PersonsMapperID IS NULL -- no spouse

-- ESP (EE and spouse only)
UPDATE HDE
SET		HD05_Coverage_Level_Code = 'ESP'
FROM	DataOut834HD HDe
INNER JOIN DataOutBAFFDependents BAFFDEs
	ON		HDe.mapJobsID = BAFFDEs.mapJobsID
	AND		HDe.PersonsMapperID = BAFFDEs.PersonsMapperID
	AND		BAFFDEs.DependentRelationID = 2
	AND 	BAFFDEs.ErrorFlag IS NULL
INNER JOIN DataOutBAFFDependentCoverage BAFFDCs
	ON		BAFFDEs.mapJobsID = BAFFDCs.mapJobsID
	AND		BAFFDEs.PersonsMapperID = BAFFDCs.PersonsMapperID
	AND		BAFFDEs.DependentsMapperID = BAFFDCs.DependentsMapperID
	AND 	BAFFDCs.ProductsID = 1
	AND 	BAFFDCs.OptionsID IN ('3','4')
	AND 	BAFFDCs.CoverageEndDate IS NULL
	AND 	BAFFDCs.ErrorFlag IS NULL
LEFT JOIN DataOutBAFFDependents BAFFDEc
	ON		HDe.mapJobsID = BAFFDEc.mapJobsID
	AND		HDe.PersonsMapperID = BAFFDEc.PersonsMapperID
	AND		BAFFDEc.DependentRelationID IN ('1','25','97')
	AND 	BAFFDEc.ErrorFlag IS NULL
LEFT JOIN DataOutBAFFDependentCoverage BAFFDCc
	ON		BAFFDEc.mapJobsID = BAFFDCc.mapJobsID
	AND		BAFFDEc.PersonsMapperID = BAFFDCc.PersonsMapperID
	AND		BAFFDEc.DependentsMapperID = BAFFDCc.DependentsMapperID
	AND 	BAFFDCc.ProductsID = 1
	AND 	BAFFDCc.OptionsID IN ('3','4')
	AND 	BAFFDCc.CoverageEndDate IS NULL
	AND 	BAFFDCc.ErrorFlag IS NULL
WHERE	HDE.mapJobsID = @intJobsID
	AND 	HDe.IsSubscriber = 1
	AND 	HDe.CoverageLevelBAFFCode IN ('53')
	AND		BAFFDCc.PersonsMapperID IS NULL -- no children

-- FAM (EE plus all dependents)
UPDATE HDE
SET		HD05_Coverage_Level_Code = 'FAM'
FROM	DataOut834HD HDe
INNER JOIN DataOutBAFFDependents BAFFDEs
	ON		HDe.mapJobsID = BAFFDEs.mapJobsID
	AND		HDe.PersonsMapperID = BAFFDEs.PersonsMapperID
	AND		BAFFDEs.DependentRelationID = 2
	AND 	BAFFDEs.ErrorFlag IS NULL 
INNER JOIN DataOutBAFFDependentCoverage BAFFDCs
	ON		BAFFDEs.mapJobsID = BAFFDCs.mapJobsID
	AND		BAFFDEs.PersonsMapperID = BAFFDCs.PersonsMapperID
	AND		BAFFDEs.DependentsMapperID = BAFFDCs.DependentsMapperID
	AND 	BAFFDCs.ProductsID = 1
	AND 	BAFFDCs.OptionsID IN ('3','4')
	AND 	BAFFDCs.CoverageEndDate IS NULL
	AND 	BAFFDCs.ErrorFlag IS NULL 
INNER JOIN DataOutBAFFDependents BAFFDEc
	ON		HDe.mapJobsID = BAFFDEc.mapJobsID
	AND		HDe.PersonsMapperID = BAFFDEc.PersonsMapperID
	AND		BAFFDEc.DependentRelationID IN ('1','25','97')
	AND 	BAFFDEc.ErrorFlag IS NULL
INNER JOIN DataOutBAFFDependentCoverage BAFFDCc
	ON		BAFFDEc.mapJobsID = BAFFDCc.mapJobsID
	AND		BAFFDEc.PersonsMapperID = BAFFDCc.PersonsMapperID
	AND		BAFFDEc.DependentsMapperID = BAFFDCc.DependentsMapperID
	AND 	BAFFDCc.ProductsID = 1
	AND 	BAFFDCc.OptionsID IN ('3','4')
	AND 	BAFFDCc.CoverageEndDate IS NULL
	AND 	BAFFDCc.ErrorFlag IS NULL
WHERE	HDE.mapJobsID = @intJobsID
	AND 	HDe.IsSubscriber = 1
	AND 	HDe.CoverageLevelBAFFCode IN ('26','53')


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
	Add from Archive HD05 that were not mapped from above. (TD #2397)
*************************************************************************/
SET @varLogMsg = '834 Track Changes'	

UPDATE HDe
SET		HD05_Coverage_Level_Code = aHDe.HD05_Coverage_Level_Code
FROM	DataOut834HD HDe
INNER JOIN ArchiveDataOut834HD aHDe
	ON		HDe.mapJobsID = aHDe.mapJobsID
	AND		HDe.PersonsMapperID = aHDe.PersonsMapperID
	AND		aHDe.HD05_Coverage_Level_Code is not null
WHERE	HDe.mapJobsID = @intJobsID
	AND 	HDe.IsSubscriber = 1
	AND 	HDe.HD05_Coverage_Level_Code IN ('1','26','53')
	AND		HDe.IncludeInFile = 1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************  
 TD # 2926
 Same as above except Dependents CoverageEndDates are not used so we can 
 update HD05 records that didn't get updated using above logic.
*************************************************************************/  
  
-- ECH (EE and dependents other than spouse)  
UPDATE HDE  
SET  HD05_Coverage_Level_Code = 'ECH'  
FROM DataOut834HD HDe  
INNER JOIN DataOutBAFFDependents BAFFDEc  
 ON  HDe.mapJobsID = BAFFDEc.mapJobsID  
 AND  HDe.PersonsMapperID = BAFFDEc.PersonsMapperID  
 AND  BAFFDEc.DependentRelationID IN ('1','25','97')  
 AND  BAFFDEc.ErrorFlag IS NULL  
INNER JOIN DataOutBAFFDependentCoverage BAFFDCc  
 ON  BAFFDEc.mapJobsID = BAFFDCc.mapJobsID  
 AND  BAFFDEc.PersonsMapperID = BAFFDCc.PersonsMapperID  
 AND  BAFFDEc.DependentsMapperID = BAFFDCc.DependentsMapperID  
 AND  BAFFDCc.ProductsID = 1  
 AND  BAFFDCc.OptionsID IN ('3','4')  
 AND  BAFFDCc.ErrorFlag IS NULL   
LEFT JOIN DataOutBAFFDependents BAFFDEs  
 ON  HDe.mapJobsID = BAFFDEs.mapJobsID  
 AND  HDe.PersonsMapperID = BAFFDEs.PersonsMapperID  
 AND  BAFFDEs.DependentRelationID = 2  
 AND  BAFFDEs.ErrorFlag IS NULL  
LEFT JOIN DataOutBAFFDependentCoverage BAFFDCs  
 ON  BAFFDEs.mapJobsID = BAFFDCs.mapJobsID  
 AND  BAFFDEs.PersonsMapperID = BAFFDCs.PersonsMapperID  
 AND  BAFFDEs.DependentsMapperID = BAFFDCs.DependentsMapperID  
 AND  BAFFDCs.ProductsID = 1  
 AND  BAFFDCs.OptionsID IN ('3','4')  
 AND  BAFFDCs.ErrorFlag IS NULL  
WHERE HDe.mapJobsID = @intJobsID  
 AND  HDe.IsSubscriber = 1  
 AND  HDe.IncludeInFile = 1  
 AND  HDe.CoverageLevelBAFFCode IN ('26','53')  
 AND  BAFFDCs.PersonsMapperID IS NULL -- no spouse  
 AND  HD05_Coverage_Level_Code NOT IN ('ECH', 'ESP', 'EMP','FAM')

  
-- ESP (EE and spouse only)  
UPDATE HDE  
SET  HD05_Coverage_Level_Code = 'ESP'  
FROM DataOut834HD HDe  
INNER JOIN DataOutBAFFDependents BAFFDEs  
 ON  HDe.mapJobsID = BAFFDEs.mapJobsID  
 AND  HDe.PersonsMapperID = BAFFDEs.PersonsMapperID  
 AND  BAFFDEs.DependentRelationID = 2  
 AND  BAFFDEs.ErrorFlag IS NULL  
INNER JOIN DataOutBAFFDependentCoverage BAFFDCs  
 ON  BAFFDEs.mapJobsID = BAFFDCs.mapJobsID  
 AND  BAFFDEs.PersonsMapperID = BAFFDCs.PersonsMapperID  
 AND  BAFFDEs.DependentsMapperID = BAFFDCs.DependentsMapperID  
 AND  BAFFDCs.ProductsID = 1  
 AND  BAFFDCs.OptionsID IN ('3','4')  
 AND  BAFFDCs.ErrorFlag IS NULL  
LEFT JOIN DataOutBAFFDependents BAFFDEc  
 ON  HDe.mapJobsID = BAFFDEc.mapJobsID  
 AND  HDe.PersonsMapperID = BAFFDEc.PersonsMapperID  
 AND  BAFFDEc.DependentRelationID IN ('1','25','97')  
 AND  BAFFDEc.ErrorFlag IS NULL  
LEFT JOIN DataOutBAFFDependentCoverage BAFFDCc  
 ON  BAFFDEc.mapJobsID = BAFFDCc.mapJobsID  
 AND  BAFFDEc.PersonsMapperID = BAFFDCc.PersonsMapperID  
 AND  BAFFDEc.DependentsMapperID = BAFFDCc.DependentsMapperID  
 AND  BAFFDCc.ProductsID = 1  
 AND  BAFFDCc.OptionsID IN ('3','4')  
 AND  BAFFDCc.ErrorFlag IS NULL  
WHERE HDE.mapJobsID = @intJobsID  
 AND  HDe.IsSubscriber = 1  
 AND  HDe.CoverageLevelBAFFCode IN ('53')  
 AND  BAFFDCc.PersonsMapperID IS NULL -- no children  
 AND  HD05_Coverage_Level_Code NOT IN ('ECH', 'ESP', 'EMP','FAM')
  
-- FAM (EE plus all dependents)  
UPDATE HDE  
SET  HD05_Coverage_Level_Code = 'FAM'  
FROM DataOut834HD HDe  
INNER JOIN DataOutBAFFDependents BAFFDEs  
 ON  HDe.mapJobsID = BAFFDEs.mapJobsID  
 AND  HDe.PersonsMapperID = BAFFDEs.PersonsMapperID  
 AND  BAFFDEs.DependentRelationID = 2  
 AND  BAFFDEs.ErrorFlag IS NULL   
INNER JOIN DataOutBAFFDependentCoverage BAFFDCs  
 ON  BAFFDEs.mapJobsID = BAFFDCs.mapJobsID  
 AND  BAFFDEs.PersonsMapperID = BAFFDCs.PersonsMapperID  
 AND  BAFFDEs.DependentsMapperID = BAFFDCs.DependentsMapperID  
 AND  BAFFDCs.ProductsID = 1  
 AND  BAFFDCs.OptionsID IN ('3','4')  
 AND  BAFFDCs.ErrorFlag IS NULL   
INNER JOIN DataOutBAFFDependents BAFFDEc  
 ON  HDe.mapJobsID = BAFFDEc.mapJobsID  
 AND  HDe.PersonsMapperID = BAFFDEc.PersonsMapperID  
 AND  BAFFDEc.DependentRelationID IN ('1','25','97')  
 AND  BAFFDEc.ErrorFlag IS NULL  
INNER JOIN DataOutBAFFDependentCoverage BAFFDCc  
 ON  BAFFDEc.mapJobsID = BAFFDCc.mapJobsID  
 AND  BAFFDEc.PersonsMapperID = BAFFDCc.PersonsMapperID  
 AND  BAFFDEc.DependentsMapperID = BAFFDCc.DependentsMapperID  
 AND  BAFFDCc.ProductsID = 1  
 AND  BAFFDCc.OptionsID IN ('3','4')  
 AND  BAFFDCc.ErrorFlag IS NULL  
WHERE HDE.mapJobsID = @intJobsID  
 AND  HDe.IsSubscriber = 1  
 AND  HDe.CoverageLevelBAFFCode IN ('26','53')  
 AND  HD05_Coverage_Level_Code NOT IN ('ECH', 'ESP', 'EMP','FAM')
 
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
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
