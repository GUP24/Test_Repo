create procedure stage.sp_Datain_Sprint_VWB_CCP_Load
	(	@intEmployersID 	as int,
		@intJobsID 			as int,
		@intLogLoadID		as int
	)
AS

/******************************************************************
Purpose :	This Proc will Load data to DataIn for VWB Life 70 Sprint load

Inputs  :   EmployersID
			JobID
			LoadLogID
		
Returns :   None

Authors	:	Ben Knox		9/09/2011		QC 136878

History:	

Notes:		
*******************************************************************/

SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	
	SET @intEmployersID = 	80
	SET @intJobsID = 		966
	SET	@intLogLoadID		= -1
*/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varLogMsg			varchar(200)
DECLARE @varStoredProc		varchar(50)

DECLARE @intTestMode		int

SET @varStoredProc = 'sp_Datain_Sprint_VWB_CCP_Load'

/************************************************************
		Archive data to ArchiveDataInSprintVWBCCP and ArchiveDataInSprintVWBCCPHistory
************************************************************/
SELECT  @intTestMode = [TestMode]
FROM	mapJobsPrefs
WHERE	[mapJobsID] = @intJobsID

IF(@intTestMode = 0)
BEGIN
	SET @varLogMsg = 'Archive DataInSprintVWBCCP to ArchiveDataInSprintVWBCCP'
	
	DELETE 	
	FROM	ArchiveDataInSprintVWBCCP
	WHERE	[mapJobsID] = @intJobsID
	

	INSERT	INTO ArchiveDataInSprintVWBCCP
	SELECT	*
	FROM 	DataInSprintVWBCCP
	WHERE	[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



	SET @varLogMsg = 'Archive DataInSprintVWBCCP to ArchiveDataInSprintVWBCCPHistory'

	INSERT	INTO ArchiveDataInSprintVWBCCPHistory
	SELECT	*
	FROM 	DataInSprintVWBCCP
	WHERE	[mapJobsID] = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

END




/************************************************************
		Delete Employee Data from BAFFInEmployeeCoverage
************************************************************/
SET @varLogMsg = 'Delete Employee Data from BAFFInEmployeeCoverage'

DELETE 
FROM 	BAFFInEmployeeCoverage
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Delete Employee Data from BAFFInEmployees
************************************************************/
SET @varLogMsg = 'Delete Employee Data from BAFFInEmployees'

DELETE 
FROM 	BAFFInEmployees
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



/************************************************************
		Delete Data from DataInVWBLife70 table
************************************************************/
SET @varLogMsg = 'Delete Data from DataInVWBLife70 for current job'

DELETE 
FROM 	DataInVWBLife70
WHERE	mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Business Rules
************************************************************/

SET @varLogMsg = 'Zero Pad SSN when less than 9 digits in DataInSprintVWBCCP'

UPDATE	DI
SET		[SSN] = REPLICATE('0',9 - LEN([SSN])) + SSN
FROM	DataInSprintVWBCCP AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN(DI.SSN) < 9
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



SET @varLogMsg = 'Add Dahses to SSN in DataInSprintVWBCCP'

UPDATE	DI
SET		[SSN] = LEFT([SSN], 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	DataInSprintVWBCCP AS DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Trim Double quote from EmployeeLastName field in DataInSprintVWBCCP'

UPDATE	DI
SET		[EmployeeLastName] = RIGHT(EmployeeLastName,LEN(EmployeeLastName)-1)
FROM	DataInSprintVWBCCP AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN([EmployeeLastName]) > 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Trim Double quote from EmployeeFirstName field in DataInSprintVWBCCP'

UPDATE	DI
SET		[EmployeeFirstName] = LEFT(EmployeeFirstName,LEN(EmployeeFirstName)-1)
FROM	DataInSprintVWBCCP AS DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN([EmployeeFirstName]) > 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Move Valid Deduction Amounts to numeric fields'

UPDATE	DI
SET		[LifeInsDeductionAmt] 			= 	CASE WHEN ISNumeric(DI.[WLLifePremium]) = 1 AND ISNumeric(DI.[ULLifePremium]) = 1 AND ISNumeric(DI.[TermLifePremium]) = 1 
											THEN Cast(DI.[WLLifePremium] as Decimal(18,2)) + Cast(DI.[ULLifePremium] as Decimal(18,2)) + Cast(DI.[TermLifePremium] as Decimal(18,2)) END,
		[STDDeductionAmt] 				= 	CASE WHEN ISNumeric(DI.[STDDeduction]) = 1 
											THEN Cast(DI.[STDDeduction] as Decimal(18,2)) END,
		[CritialIllnessDeductionAmt] 	= 	CASE WHEN ISNumeric(DI.[CritialIllnessDeduction]) = 1
											THEN Cast(DI.[CritialIllnessDeduction] as Decimal(18,2)) END,
		[AccidentDeductionAmt] 			= 	CASE WHEN ISNumeric(DI.[AccidentDeduction]) = 1 AND ISNumeric(DI.[GroupAccidentPremium]) = 1
											THEN Cast(DI.[AccidentDeduction] as Decimal(18,2)) + Cast(DI.[GroupAccidentPremium] as Decimal(18,2)) END,
		[HospitalIndemnityDeductionAmt] = 	CASE WHEN ISNumeric(DI.[HospitalIndemnityDeduction]) = 1
											THEN Cast(DI.[HospitalIndemnityDeduction] as Decimal(18,2)) END,		
		[CancerDeductionAmt] 			= 	CASE WHEN ISNumeric(DI.[CancerDeduction]) = 1 
											THEN Cast(DI.[CancerDeduction] as Decimal(18,2)) END,		
		[OtherDeductionAmt] 			= 	CASE WHEN ISNumeric(DI.[OtherDeduction]) = 1
											THEN Cast(DI.[OtherDeduction] as Decimal(18,2)) END,		
		[TotalDeductionAmt] 			= 	CASE WHEN ISNumeric(DI.[TotalDeduction]) = 1 
											THEN Cast(DI.[TotalDeduction] as Decimal(18,2)) END
FROM	DataInSprintVWBCCP AS DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/************************************************************
	Cross-Tabulize Data from DataInSprintVWBCCP into DataInVWBLife70
************************************************************/

SET @varLogMsg = 'XTab Data  - Create #X'

DECLARE @intTotal as int
DECLARE @intCount as int
DECLARE @varSQL as varchar(8000)

DECLARE @varDeductionType as varchar(7)
DECLARE @varDeductionFieldName as varchar(100)
DECLARE @varProductBAFFCode as varchar(30)
DECLARE @varAdditionalJoin as varchar(3000)
DECLARE @varAdditionalCondition as varchar(3000)

SET @intCount = 0

CREATE TABLE #X
(
	RecordID int Identity(1,1),
	DeductionType varchar(7),
	DeductionFieldName varchar(100),
	ProductBAFFCode varchar(30),
	AdditionalJoin varchar(3000),
	AdditionalCondition varchar(3000)
)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



SET @varLogMsg = 'XTab Data  - Load #X with carrier settings for ProductBAFFCode mapping'

INSERT INTO #X (DeductionType, DeductionFieldName,ProductBAFFCode, AdditionalJoin,AdditionalCondition)
SELECT 	DeductionType, DeductionFieldName,ProductBAFFCode, AdditionalJoin,AdditionalCondition
FROM	carVWBCCP c
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'XTab Data  - Get Count'

SELECT @intTotal = Count(*) 
FROM #X
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

WHILE (@intCount < @intTotal)
BEGIN

	SET @intCount = @intCount + 1
	
	SET @varLogMsg = 'XTab Data  - Loop Count #' + cast(@intCount as varchar)
	
	SELECT	
		@varDeductionType = DeductionType,
		@varDeductionFieldName = DeductionFieldName,
		@varProductBAFFCode = ProductBAFFCode,
		@varAdditionalJoin = ISNULL(AdditionalJoin,''),
		@varAdditionalCondition= ISNULL(AdditionalCondition,'')
	FROM #X
	WHERE RecordID = @intCount
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
	/*	
	SET @varSQL = '
	INSERT INTO DataInVWBCCPxTab 
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		EmployeeName,
		SSN,
		PayrollFrequency,
		DeductionType,
		DeductionAmt,
		EffectiveDateOfChange,
		ProductBAFFCode,
		ErrorFlag
	)
	
	SELECT 
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		EmployeeFirstName + '' '' + EmployeeLastName,
		SSN,
		PayrollFrequency,
		''' + @varDeductionType + ''' as DeductionType,
		ISNULL(' + @varDeductionFieldName + 'amt,0) as DeductionAmt,
		EffectiveDateOfChange,
		''' + @varProductBAFFCode + ''',
		CASE WHEN ISNULL(' + @varDeductionFieldName + 'Amt,-1) = -1 THEN -1 ELSE NULL END
	FROM DataInVWBCCP ' + @varAdditionalJoin + '
	WHERE [mapJobsID] = ' + Cast(@intJobsID as varchar) + ' ' + @varAdditionalCondition
	*/
	
		SET @varSQL = '
		INSERT INTO DataInVWBLife70 
		(
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			PersonsID,
			SubscriberMapperID,
			IsSubscriber,
			PersonsMapperID,
			DependentsMapperID,
			MapperID,
			LastName,
			FirstName,
			MiddleInitial,
			SocialSecurityNumber,
			DeductionAmount,
			TransactionType,
			ProductTypePlanCode, 
			EffectiveDate,
			DeductionAmt,
			ProductBAFFCode,
			ErrorFlag
		)
		
		SELECT 
			mapEmployersID,
			mapJobsID,
			mapFileLoadLogID,
			PersonsID,
			SubscriberMapperID,
			IsSubscriber,
			PersonsMapperID,
			DependentsMapperID,
			MapperID,
			LEFT(EmployeeLastName,20),
			LEFT(EmployeeFirstName,20),
			'''' as MiddleInitial,
			SSN,
			0,
			CASE WHEN ' + @varDeductionFieldName + 'Amt = 0 THEN ''D'' ELSE ''C'' END as TransactionType,
			''' + @varProductBAFFCode + ''' as ProductTypePlanCode,
			EffectiveDateOfChange,
			ISNULL(' + @varDeductionFieldName + 'amt,0) as DeductionAmt,
			''' + @varProductBAFFCode + ''' as ProductBAFFCode,
			CASE WHEN ISNULL(' + @varDeductionFieldName + 'Amt,-1) = -1 THEN -1 ELSE NULL END
		FROM DataInSprintVWBCCP ' + @varAdditionalJoin + '
		WHERE [mapJobsID] = ' + Cast(@intJobsID as varchar) + ' ' + @varAdditionalCondition

	SET @varLogMsg = 'XTab Data  Deduction Type = ' + @varDeductionType 
	
	EXEC (@varSQL)
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
		
END


SET @varLogMsg = 'XTab Data  Completed, Drop #X Table' + cast(@intCount as varchar)
	

DROP TABLE #X
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Format Deduction Amount field in Life70
************************************************************/

SET @varLogMsg = 'Format Deduction Amount field in Life70 - Remove decimal'

UPDATE	DI
SET 	DeductionAmount = REPLACE(DeductionAmount,'.','')
FROM	DataInVWBLife70 DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/************************************************************
		Set DeductionAmt * 100 (for compatibility with Life70 files)
************************************************************/
SET @varLogMsg = 'Set DeductionAmt * 100 (for compatibility with Life70 files)'

UPDATE	DI
SET 	DeductionAmt = DeductionAmt * 100
FROM	DataInVWBLife70 DI
WHERE	DI.[mapJobsID] = @intJobsID
AND 	DeductionAmt IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Update Deduction Amount field in Life70
************************************************************/
SET @varLogMsg = 'Update Deduction Amount field in Life70'

UPDATE	DI
SET 	DeductionAmount = Right(REPLACE(Cast(DeductionAmt as varchar),'.',''),10)
FROM	DataInVWBLife70 DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Remove trailing zeros from Deduction Amount Field in life70
************************************************************/
SET @varLogMsg = 'Remove trailing zeros from Deduction Amount Field in life70'

UPDATE	DI
SET 	DeductionAmount = LEFT(DeductionAmount,LEN(DeductionAmount)-2)
FROM	DataInVWBLife70 DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		LEN(DeductionAmount) > 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
	
/************************************************************
		Remove 00.00 from Deduction Amount 
************************************************************/
SET @varLogMsg = 'Remove 00.00 from Deduction Amount in Life 70 record'

UPDATE	DI
SET		DeductionAmount = '0000'
FROM	DataInVWBLife70 DI
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[DeductionAmount] = '00.00'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	
/************************************************************
		Finalize Add Leading Zeros
************************************************************/
SET @varLogMsg = 'Finalize Add Leading Zeros in Life70'

UPDATE	DI
SET 	DeductionAmount = REPLICATE('0',5-Len([DeductionAmount])) + [DeductionAmount]
FROM	DataInVWBLife70 DI
WHERE	DI.[mapJobsID] = @intJobsID
AND 	Len(Cast(DeductionAmt as varchar)) < 5
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	
/************************************************************
		Insert new Employee Data for BAFFInEmployeeCoverage
************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping @intEmployersID, @intJobsID, @intLogLoadID, 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Delete Employee Data from BAFFInEmployees where no 
		record exists in the DataInVWBLife70 table
************************************************************/
SET @varLogMsg = 'Delete Employee Data from BAFFInEmployees where no record exists in DataInCCP'

DELETE 
FROM 	BAFFInEmployees
WHERE	[mapJobsID] = @intJobsID
AND		[SSN] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/************************************************************
		Delete Employee Coverage Data from ArchiveBAFFInEmployeeCoverage
************************************************************/
SET @varLogMsg = 'Delete Employee Coverage Data from ArchiveBAFFInEmployeeCoverage'

DELETE 
FROM 	ArchiveBAFFInEmployeeCoverage
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/************************************************************
		Archive data to ArchiveBAFFInEmployeeCoverage
************************************************************/
SET @varLogMsg = 'Archive EmployeeCoverage Data from ArchiveBAFFInEmployeeCoverage'

INSERT	INTO ArchiveBAFFInEmployeeCoverage
SELECT	*
FROM 	BAFFInEmployeeCoverage
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/************************************************************
		Archive data to DataInVWBLife70
************************************************************/
SET @varLogMsg = 'Archive Data to ArchiveDataInVWBLife70'

INSERT	INTO ArchiveDataInVWBLife70
SELECT	*
FROM 	DataInVWBLife70
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	






RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting the BAFFInEmployeeCoverage Table.'
			WHEN 2 THEN 'Error There was a Problem Inserting data into the BAFFInEmployeeCoverage Table.'
			WHEN 3 THEN 'Error There was a Problem Deleting the ArchiveBAFFInEmployeeCoverage Table.'
			WHEN 4 THEN 'Error There was a Problem Inserting data into the ArchiveBAFFInEmployeeCoverage Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
