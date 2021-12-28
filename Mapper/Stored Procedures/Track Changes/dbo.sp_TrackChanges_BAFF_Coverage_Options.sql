create procedure stage.sp_TrackChanges_BAFF_Coverage_Options(	@intEmployersID as  int,
								@intJobsID 	as int,
								@intTestMode 	as int,
								@intLogLoadID	as int)
								


AS

/******************************************************************
Purpose :   This Proc will Determine Changes for BAFF Coverage Records


Inputs  :   	EmployersID
		JobID
		intTestMode
		intLogLoadID
		
Returns :   	None

Authors	:	Christopher Richards		2/18/2002

History:	
		
*******************************************************************/

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID	int
	DECLARE	@intTestMode	int
	DECLARE	@intLogLoadID	int
	
	SET 	@intEmployersID = 53
	SET 	@intJobsID 	= 208
	SET	@intTestMode 	= 1
	SET	@intLogLoadID 	= -1
*/

SET NOCOUNT ON


/*******************************************************
Delete the Old Tables
*******************************************************/
DELETE
FROM	DataOutBAFF11EmployeeTerminationCoverage
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID

DELETE
FROM	DataOutBAFF11DependentTerminationCoverage
WHERE	mapEmployersID = @intEmployersID
AND	mapJobsID = @intJobsID


/***********************
DETECT CHANGES
T	Record in the ArchiveDataOutBAFF11EmployeeCoverage
	These are records that we have already sent through the Job
***********************/

/***************************	
--Ident New Records
***************************/
/**********************************************************************************************	
--				DataOutBAFF11EmployeeCoverage
**********************************************************************************************/
--Get the new Tables
INSERT	INTO DataOutBAFF11EmployeeTerminationCoverage
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[RecordType],
	[SSN],
	[ProductsID],
	[OptionsID],
	[HasCOB],
	[CoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[PayPeriodCost],
	[GoalAmount],
	[MonthlyCost],
	[MonthlyPremium],
	[Volume],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[ErrorFlag],
	[ActionFlag])
SELECT	ADO.[mapEmployersID],
	ADO.[mapJobsID],
	@intLogLoadID,		--ADO.[mapFileLoadLogID],
	ADO.[RecordID],
	ADO.[PersonsID],
	'TE',
	ADO.[SSN],
	ADO.[ProductsID],
	ADO.[OptionsID],
	ADO.[HasCOB],
	ADO.[CoverageLevelsID],
	ADO.[CoverageBeginDate],
	ADO.[CoverageChangeDate],
	ISNULL(ADO.[CoverageEndDate],DATEADD(dd,-1,CAST(DO.CoverageBeginDate as varchar))) as CoverageEndDate,	--ADO.[CoverageEndDate],
	ADO.[COBRABeginDate],
	ADO.[COBRAEndDate],
	ADO.[COBRAPaidThruDate],
	ADO.[EventDate],
	ADO.[PCPName1],
	ADO.[PCPName2],
	ADO.[PayPeriodCost],
	ADO.[GoalAmount],
	ADO.[MonthlyCost],
	ADO.[MonthlyPremium],
	ADO.[Volume],
	ADO.[EmployerKey],
	ADO.[ElectionTypeName],
	ADO.[EventName],
	ADO.[ErrorFlag],
	'T'			--ADO.[ActionFlag] 
FROM	DataOutBAFF11EmployeeCoverage DO
	INNER JOIN ArchiveDataOutBAFF11EmployeeCoverage ADO 
		ON 	DO.mapEmployersID 	= ADO.mapEmployersID
		AND	DO.mapJobsID 		= ADO.mapJobsID
		AND	DO.SSN 			= ADO.SSN
		AND	DO.ProductsID 		= ADO.ProductsID
WHERE 	DO.mapEmployersID = @intEmployersID
AND 	DO.mapJobsID = @intJobsID
AND 	DO.OptionsID <> ADO.OptionsID
AND	(ADO.ActionFlag <> 'T'
	OR	ADO.ActionFlag IS NULL)

--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'CoverageEndDate',	101

IF @intTestMode = 0
	BEGIN

	--Insert the New Record into the History Table
	INSERT	INTO ArchiveDataOutBAFF11EmployeeCoverageHistory
	SELECT	ADO.*
	FROM	ArchiveDataOutBAFF11EmployeeCoverage ADO
		INNER JOIN DataOutBAFF11EmployeeTerminationCoverage ETC
			ON 	ADO.mapEmployersID	= ETC.mapEmployersID
			AND	ADO.mapJobsID 		= ETC.mapJobsID
			AND	ADO.SSN			= ETC.SSN
			AND	ADO.ProductsID		= ETC.ProductsID
			AND	ADO.OptionsID		= ETC.OptionsID
	WHERE	ETC.mapEmployersID = @intEmployersID
	AND	ETC.mapJobsID = @intJobsID
	AND	(ADO.ActionFlag <> 'T'
		OR	ADO.ActionFlag IS NULL)
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutBAFF11EmployeeCoverage ADO
		INNER JOIN DataOutBAFF11EmployeeTerminationCoverage ETC
			ON 	ADO.mapEmployersID	= ETC.mapEmployersID
			AND	ADO.mapJobsID 		= ETC.mapJobsID
			AND	ADO.SSN			= ETC.SSN
			AND	ADO.ProductsID		= ETC.ProductsID
			AND	ADO.OptionsID		= ETC.OptionsID
	WHERE	ETC.mapEmployersID = @intEmployersID
	AND	ETC.mapJobsID = @intJobsID
	

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBAFF11EmployeeTerminationCoverage
	SELECT	*
	FROM	DataOutBAFF11EmployeeTerminationCoverage
	WHERE	mapEmployersID = @intEmployersID
	AND	mapJobsID = @intJobsID
	
	END




/**********************************************************************************************	
--				DataOutBAFF11DependentCoverage
**********************************************************************************************/
--Get the new Tables

INSERT	INTO DataOutBAFF11DependentTerminationCoverage
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordID],
	[PersonsID],
	[RecordType],
	[ProductsID],
	[OptionsID],
	[DependentsID],
	[HasCOB],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABeginDate],
	[COBRAEndDate],
	[COBRAPaidThruDate],
	[PCPName1],
	[PCPName2],
	[EmployerKey],
	[ElectionTypeName],
	[EventName],
	[ErrorFlag],
	[ActionFlag] )
SELECT	ADC.[mapEmployersID],
	ADC.[mapJobsID],
	@intLogLoadID,		--Insert the LoadLogID
	ADC.[RecordID],
	ADC.[PersonsID],
	'TD',
	ADC.[ProductsID],
	ADC.[OptionsID],
	ADC.[DependentsID],
	ADC.[HasCOB],
	ADC.[CoverageBeginDate],
	ADC.[CoverageChangeDate],
	ISNULL(ADC.[CoverageEndDate],DATEADD(dd,-1,CAST(DC.CoverageBeginDate as varchar))) as CoverageEndDate,
	ADC.[COBRABeginDate],
	ADC.[COBRAEndDate],
	ADC.[COBRAPaidThruDate],
	ADC.[PCPName1],
	ADC.[PCPName2],
	ADC.[EmployerKey],
	ADC.[ElectionTypeName],
	ADC.[EventName],
	ADC.[ErrorFlag],
	'T' 			--Insert the 'T' for a Terminated Record
FROM	DataOutBAFF11DependentCoverage DC
	INNER JOIN DataOutBAFF11Dependents D
		ON 	DC.mapEmployersID 	= D.mapEmployersID
		AND	DC.mapJobsID 		= D.mapJobsID
		AND	DC.DependentsID 	= D.DependentsID
	INNER JOIN ArchiveDataOutBAFF11Dependents AD
		ON	D.EmployeeSSN		= AD.EmployeeSSN
		AND	D.DependentOrder	= AD.DependentOrder
	INNER JOIN ArchiveDataOutBAFF11DependentCoverage ADC
		ON	AD.mapEmployersID	= ADC.mapEmployersID
		AND	AD.mapJobsID		= ADC.mapJobsID
		AND	AD.DependentsID		= ADC.DependentsID
WHERE 	DC.mapEmployersID = @intEmployersID
AND 	DC.mapJobsID = @intJobsID
AND	DC.ProductsID = ADC.ProductsID
AND 	DC.OptionsID <> ADC.OptionsID
AND	(ADC.ActionFlag <> 'T'
	OR	ADC.ActionFlag IS NULL)

--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFF11EmployeeTerminationCoverage', 'CoverageEndDate',	101

IF @intTestMode = 0
	BEGIN

	INSERT 	INTO ArchiveDataOutBAFF11DependentCoverageHistory
	SELECT	ADO.*
	FROM	ArchiveDataOutBAFF11DependentCoverage ADO
		INNER JOIN DataOutBAFF11DependentTerminationCoverage DTC
			ON 	ADO.mapEmployersID	= DTC.mapEmployersID
			AND	ADO.mapJobsID 		= DTC.mapJobsID
			AND	ADO.RecordID		= DTC.RecordID
	WHERE	DTC.mapEmployersID = @intEmployersID
	AND	DTC.mapJobsID = @intJobsID
	AND	(ADO.ActionFlag <> 'T'
		AND	ADO.ActionFlag IS NULL)

	DELETE	ADO
	FROM	ArchiveDataOutBAFF11DependentCoverage ADO
		INNER JOIN DataOutBAFF11DependentTerminationCoverage DTC
			ON 	ADO.mapEmployersID	= DTC.mapEmployersID
			AND	ADO.mapJobsID 		= DTC.mapJobsID
			AND	ADO.RecordID		= DTC.RecordID
	WHERE	DTC.mapEmployersID = @intEmployersID
	AND	DTC.mapJobsID = @intJobsID
	AND	(ADO.ActionFlag <> 'T'
		AND	ADO.ActionFlag IS NULL)

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBAFF11DependentTerminationCoverage
	SELECT	*
	FROM	DataOutBAFF11DependentTerminationCoverage
	WHERE	mapEmployersID = @intEmployersID
	AND	mapJobsID = @intJobsID
	
	END




/*************************************************************************
Insert new records into the Archive Tables
*************************************************************************/
if @intTestMode = 0
	BEGIN
	
	--Insert the Person Records
	INSERT 	INTO ArchiveDataOutBAFF11Employees
	SELECT	P.*
	FROM	DataOutBAFF11Employees	P
		LEFT JOIN ArchiveDataOutBAFF11Employees AP
			ON	P.mapEmployersID	= AP.mapEmployersID
			AND	P.mapJobsID		= AP.mapJobsID
			AND	P.SSN			= AP.SSN
	WHERE	P.mapEmployersID = @intEmployersID
	AND	P.mapJobsID = @intJobsID
	AND	AP.mapEmployersID IS NULL
		
	--Insert the Dependent Records
	INSERT 	INTO ArchiveDataOutBAFF11Dependents
	SELECT	D.*
	FROM	DataOutBAFF11Dependents	D
		LEFT JOIN ArchiveDataOutBAFF11Dependents AD
			ON	D.mapEmployersID	= AD.mapEmployersID
			AND	D.mapJobsID		= AD.mapJobsID
			AND	D.EmployeeSSN		= AD.EmployeeSSN
			AND	D.DependentOrder	= AD.DependentOrder
	WHERE	D.mapEmployersID = @intEmployersID
	AND	D.mapJobsID = @intJobsID
	AND	AD.mapEmployersID IS NULL
	
	--Insert the PersonCoverage Records
	INSERT 	INTO ArchiveDataOutBAFF11EmployeeCoverage
	SELECT	EC.*
	FROM	DataOutBAFF11EmployeeCoverage	EC
		LEFT JOIN ArchiveDataOutBAFF11EmployeeCoverage AEC
			ON	EC.mapEmployersID	= AEC.mapEmployersID
			AND	EC.mapJobsID		= AEC.mapJobsID
			AND	EC.SSN			= AEC.SSN
			AND	EC.ProductsID		= AEC.ProductsID
	WHERE	EC.mapEmployersID = @intEmployersID
	AND	EC.mapJobsID = @intJobsID
	AND	(AEC.mapEmployersID IS NULL
		AND	(AEC.ActionFlag <> 'T'
			OR	AEC.ActionFlag IS NULL))
		
	--Insert the Dependent Coverage Records
	INSERT 	INTO ArchiveDataOutBAFF11DependentCoverage 
	SELECT 	DC.*
	FROM	DataOutBAFF11DependentCoverage DC
		INNER JOIN DataOutBAFF11Dependents D
			ON 	DC.mapEmployersID 	= D.mapEmployersID
			AND	DC.mapJobsID 		= D.mapJobsID
			AND	DC.DependentsID 	= D.DependentsID
		LEFT JOIN ArchiveDataOutBAFF11Dependents AD
			ON	D.EmployeeSSN		= AD.EmployeeSSN
			AND	D.DependentOrder	= AD.DependentOrder
		LEFT JOIN ArchiveDataOutBAFF11DependentCoverage ADC
			ON	AD.mapEmployersID	= ADC.mapEmployersID
			AND	AD.mapJobsID		= ADC.mapJobsID
			AND	AD.DependentsID		= ADC.DependentsID
	WHERE 	DC.mapEmployersID = @intEmployersID
	AND	DC.mapJobsID = @intJobsID
	AND	(ADC.mapEmployersID IS NULL
		AND	(ADC.ActionFlag <> 'T'
			OR	ADC.ActionFlag IS NULL))
	
	END



go
dba.stagetodbo
go
