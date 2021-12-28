/******** File 	-  BAFF Coverage	******** 
 ******** Created By   - Christopher Richards	******** 
 ******** Date 	- 2/18/2002	 		********/
   
/***************************************************************   
****************************************************************
****************************************************************
MAKE SURE YOU REMOVE ALL THE $ IN THIS TEMPLATE
****************************************************************
****************************************************************
***************************************************************/

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_BAFF_40]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_BAFF_40]
GO

CREATE PROCEDURE [dbo].[sp_TrackChanges_BAFF_40]
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)
								
WITH ENCRYPTION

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

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBaseTranCount	int

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intTestMode	int
	DECLARE	@intLogLoadID	int
	
	SET 	@intEmployersID = 53
	SET 	@intJobsID 		= 208
	SET		@intTestMode 	= 1
	SET		@intLogLoadID 	= -1
*/

SET NOCOUNT ON



/**************************************	
--Get the Defaults - BASE Tran Count
**************************************/
SET	@intBaseTranCount = @@TRANCOUNT

/***********************
DETECT CHANGES
T	Record in the ArchiveDataOutBAFFEmployeeCoverage
	These are records that we have already sent through the Job
***********************/
/**********************************************************************************************	
--				DataOutBAFFEmployeeCoverage
**********************************************************************************************/
--Get the new Tables
INSERT	INTO DataOutBAFFEmployeeTerminationCoverage
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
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
		[CoverageCobraFlag],
		[DataChangeDate],
		[ProductStartDate],
		[CarrierStartDate],
		[CarrierTerminationDate],
		[ProdOptCovTerminationDate],
		[CoverageCostChangeDate],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT	
				ADO.[mapEmployersID],
				ADO.[mapJobsID],
				@intFileLoadLogID,
				--ADO.[RecordID],
				ADO.[PersonsID],
				ADO.[PersonsMapperID],
				ADO.[DependentsMapperID],
				ADO.[MapperID],
				'TE',
				ADO.[SSN],
				ADO.[ProductsID],
				ADO.[OptionsID],
				ADO.[HasCOB],
				ADO.[CoverageLevelsID],
				ADO.[CoverageBeginDate],
				ADO.[CoverageChangeDate],
				ISNULL(ADO.[CoverageEndDate],DATEADD(dd,-1,CAST(DO.CoverageBeginDate as varchar))) as CoverageEndDate,	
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
				ADO.[CoverageCobraFlag],
				ADO.[DataChangeDate],
				ADO.[ProductStartDate],
				ADO.[CarrierStartDate],
				ADO.[CarrierTerminationDate],
				ADO.[ProdOptCovTerminationDate],
				ADO.[CoverageCostChangeDate],
				ADO.[ErrorFlag],
				'T' 
		FROM	DataOutBAFFEmployeeCoverage DO
				INNER JOIN ArchiveDataOutBAFFEmployeeCoverage ADO 
								ON 	DO.mapEmployersID 	= ADO.mapEmployersID
								AND	DO.mapJobsID 		= ADO.mapJobsID
								AND	DO.MapperID 		= ADO.MapperID
								AND	DO.ProductsID 		= ADO.ProductsID
		WHERE 	DO.mapEmployersID = @intEmployersID
		AND 	DO.mapJobsID = @intJobsID
		AND 	DO.OptionsID <> ADO.OptionsID
		AND		(
					ADO.ActionFlag <> 'T'	
					OR	ADO.ActionFlag IS NULL
				)
	)
	

IF @@ERROR != 0 
	BEGIN
	SET @intError = 2
	GOTO ERRORHANDLER
	END
	
	
/**********************************************************************************************	
--				DataOutBAFFDependentCoverage
**********************************************************************************************/
--Get the new Tables

INSERT	INTO DataOutBAFFDependentTerminationCoverage
	(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		--[RecordID],
		[PersonsID],
		[PersonsMapperID],
		[DependentsMapperID],
		[MapperID],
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
		[EventDate],
		[CoverageCOBRAFlag],
		[OverageFlag],
		[DataChangeDate],
		[ErrorFlag],
		[ActionFlag] 
	)
	(
		SELECT	
				ADO.[mapEmployersID],
				ADO.[mapJobsID],
				ADO.[mapFileLoadLogID],
				--ADO.[RecordID],
				ADO.[PersonsID],
				ADO.[PersonsMapperID],
				ADO.[DependentsMapperID],
				ADO.[MapperID],
				'TD',
				ADO.[ProductsID],
				ADO.[OptionsID],
				ADO.[DependentsID],
				ADO.[HasCOB],
				ADO.[CoverageBeginDate],
				ADO.[CoverageChangeDate],
				ISNULL(ADO.[CoverageEndDate],DATEADD(dd,-1,CAST(DO.CoverageBeginDate as varchar))) as CoverageEndDate,
				ADO.[COBRABeginDate],
				ADO.[COBRAEndDate],
				ADO.[COBRAPaidThruDate],
				ADO.[PCPName1],
				ADO.[PCPName2],
				ADO.[EmployerKey],
				ADO.[ElectionTypeName],
				ADO.[EventName],
				ADO.[EventDate],
				ADO.[CoverageCOBRAFlag],
				ADO.[OverageFlag],
				ADO.[DataChangeDate],
				ADO.[ErrorFlag],
				'T' 		--Insert the 'T' for a Terminated Record
		FROM	DataOutBAFFDependentCoverage DO
				INNER JOIN ArchiveDataOutBAFFDependentCoverage ADO
								ON 	DO.mapEmployersID 	= ADO.mapEmployersID
								AND	DO.mapJobsID 		= ADO.mapJobsID
								AND	DO.MapperID 		= ADO.MapperID
								AND	DO.ProductsID 		= ADO.ProductsID
		WHERE 	DO.mapEmployersID = @intEmployersID
		AND 	DO.mapJobsID = @intJobsID
		AND 	DO.OptionsID <> ADO.OptionsID
		AND		(
					ADO.ActionFlag <> 'T' 
					OR	ADO.ActionFlag IS NULL
				)
	)

IF @@ERROR != 0 
	BEGIN
	SET @intError = 6
	GOTO ERRORHANDLER
	END

--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageEndDate',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'CoverageEndDate',	101




/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
IF @intTestMode = 0
	BEGIN

	/**********************************************************************************************	
	--		Start the Transaction
	**********************************************************************************************/
	BEGIN TRANSACTION 
	
	/**********************************************************************************************	
	--				Employee Coverage / Terminated Coverage
	**********************************************************************************************/
	--Insert the New Record into the History Table
	INSERT	INTO ArchiveDataOutBAFFEmployeeCoverageHistory
	SELECT	ADO.*
	FROM	ArchiveDataOutBAFFEmployeeCoverage ADO
			INNER JOIN DataOutBAFFEmployeeTerminationCoverage ETC
								ON 	ADO.mapEmployersID	= ETC.mapEmployersID
								AND	ADO.mapJobsID 		= ETC.mapJobsID
								AND	ADO.MapperID		= ETC.MapperID
								AND	ADO.ProductsID		= ETC.ProductsID
								AND	ADO.OptionsID		= ETC.OptionsID
	WHERE	ETC.mapEmployersID = @intEmployersID
	AND		ETC.mapJobsID = @intJobsID
	AND		(
				ADO.ActionFlag <> 'T' 
				OR	ADO.ActionFlag IS NULL
			)

	IF @@ERROR != 0 
		BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutBAFFEmployeeCoverage ADO
			INNER JOIN DataOutBAFFEmployeeTerminationCoverage ETC
								ON 	ADO.mapEmployersID	= ETC.mapEmployersID
								AND	ADO.mapJobsID 		= ETC.mapJobsID
								AND	ADO.MapperID		= ETC.MapperID
								AND	ADO.ProductsID		= ETC.ProductsID
								AND	ADO.OptionsID		= ETC.OptionsID
	WHERE	ETC.mapEmployersID = @intEmployersID
	AND		ETC.mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBAFFEmployeeTerminationCoverage
	SELECT	*
	FROM	DataOutBAFFEmployeeTerminationCoverage
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
		END


	/**********************************************************************************************	
	--				Dependent Coverage / Terminated Coverage
	**********************************************************************************************/

	INSERT 	INTO ArchiveDataOutBAFFDependentCoverageHistory
	SELECT	ADO.*
	FROM	ArchiveDataOutBAFFDependentCoverage ADO
			INNER JOIN DataOutBAFFDependentTerminationCoverage DTC
								ON 	ADO.mapEmployersID	= DTC.mapEmployersID
								AND	ADO.mapJobsID 		= DTC.mapJobsID
								AND	ADO.MapperID		= DTC.MapperID
								AND	ADO.ProductsID		= DTC.ProductsID
								AND	ADO.OptionsID		= DTC.OptionsID
	WHERE	DTC.mapEmployersID = @intEmployersID
	AND		DTC.mapJobsID = @intJobsID
	AND		(
				ADO.ActionFlag <> 'T'
				OR	ADO.ActionFlag IS NULL
			)

	IF @@ERROR != 0 
		BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
		END

	DELETE	ADO
	FROM	ArchiveDataOutBAFFDependentCoverage ADO
			INNER JOIN DataOutBAFFDependentTerminationCoverage DTC
								ON 	ADO.mapEmployersID	= DTC.mapEmployersID
								AND	ADO.mapJobsID 		= DTC.mapJobsID
								AND	ADO.MapperID		= DTC.MapperID
								AND	ADO.ProductsID		= DTC.ProductsID
								AND	ADO.OptionsID		= DTC.OptionsID
	WHERE	DTC.mapEmployersID = @intEmployersID
	AND		DTC.mapJobsID = @intJobsID

	IF @@ERROR != 0 
		BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBAFFDependentTerminationCoverage
	SELECT	*
	FROM	DataOutBAFFDependentTerminationCoverage
	WHERE	mapEmployersID = @intEmployersID
	AND		mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
		END

	
	/**********************************************************************************************	
	--		Insert new records into the Archive Tables
	**********************************************************************************************/
	--Insert the Person Records
	INSERT 	INTO ArchiveDataOutBAFFEmployees
	SELECT	P.*
	FROM	DataOutBAFFEmployees	P
			LEFT JOIN ArchiveDataOutBAFFEmployees AP
								ON	P.mapEmployersID	= AP.mapEmployersID
								AND	P.mapJobsID			= AP.mapJobsID
								AND	P.MapperID			= AP.MapperID
	WHERE	P.mapEmployersID = @intEmployersID
	AND		P.mapJobsID = @intJobsID
	AND		AP.mapEmployersID IS NULL
		
	IF @@ERROR != 0 
		BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
		END

	--Insert the Dependent Records
	INSERT 	INTO ArchiveDataOutBAFFDependents
	SELECT	D.*
	FROM	DataOutBAFFDependents	D
			LEFT JOIN ArchiveDataOutBAFFDependents AD
								ON	D.mapEmployersID	= AD.mapEmployersID
								AND	D.mapJobsID			= AD.mapJobsID
								AND	D.MapperID			= AD.MapperID
	WHERE	D.mapEmployersID = @intEmployersID
	AND		D.mapJobsID = @intJobsID
	AND		AD.mapEmployersID IS NULL
	
	IF @@ERROR != 0 
		BEGIN
		SET @intError = 11
		GOTO ERRORHANDLER
		END

	--Insert the PersonCoverage Records
	INSERT 	INTO ArchiveDataOutBAFFEmployeeCoverage
	SELECT	EC.*
	FROM	DataOutBAFFEmployeeCoverage	EC
			LEFT JOIN ArchiveDataOutBAFFEmployeeCoverage AEC
								ON	EC.mapEmployersID	= AEC.mapEmployersID
								AND	EC.mapJobsID		= AEC.mapJobsID
								AND	EC.MapperID			= AEC.MapperID
								AND	EC.ProductsID		= AEC.ProductsID
	WHERE	EC.mapEmployersID = @intEmployersID
	AND		EC.mapJobsID = @intJobsID
	AND		(
				AEC.mapEmployersID IS NULL
				AND	
					(
						AEC.ActionFlag <> 'T'
						OR	AEC.ActionFlag IS NULL
					)
			)
		
	IF @@ERROR != 0 
		BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
		END

	--Insert the Dependent Coverage Records
	INSERT 	INTO ArchiveDataOutBAFFDependentCoverage 
	SELECT 	DC.*
	FROM	DataOutBAFFDependentCoverage DC
			LEFT JOIN ArchiveDataOutBAFFDependentCoverage ADC
								ON	DC.mapEmployersID	= ADC.mapEmployersID
								AND	DC.mapJobsID		= ADC.mapJobsID
								AND	DC.MapperID			= ADC.MapperID
								AND	DC.ProductsID		= ADC.ProductsID
	WHERE 	DC.mapEmployersID = @intEmployersID
	AND		DC.mapJobsID = @intJobsID
	AND		(
				ADC.mapEmployersID IS NULL
				AND	
					(
						ADC.ActionFlag <> 'T'
						OR	ADC.ActionFlag IS NULL
					)
			)
	
	IF @@ERROR != 0 
		BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
		END



	/**********************************************************************************************	
	--		Commit the Transaction
	**********************************************************************************************/
	COMMIT TRANSACTION
	
	
	END



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION

	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Inserting the Employee TC Records in the DataOut Table'
			WHEN 3 THEN 'Error There was a Problem Inserting TC Records into the Hisotry Table'
			WHEN 4 THEN 'Error There was a Problem Deleting the TC Records from the Archive Table'
			WHEN 5 THEN 'Error There was a Problem Inserting the Current TC records in the TC Archive Table'
			WHEN 6 THEN 'Error There was a Problem Inserting the TD Records into the DataOut Table'
			WHEN 7 THEN 'Error There was a Problem Inserting the TD Record into the History Table'
			WHEN 8 THEN 'Error There was a Problem Deleting the TD Record from the Arhive TAble'
			WHEN 9 THEN 'Error There was a Problem Inserting the New TD Records into the Archive Table'
			WHEN 10 THEN 'Error There was a Problem Inserting New Employees into the Arhive Table'
			WHEN 11 THEN 'Error There was a Problem Inserting New Dependents into the Archive Table'
			WHEN 12 THEN 'Error There was a Problem Inserting New EC Records into the Archive Table'
			WHEN 13 THEN 'Error There was a Problem Inserting New DC Records into the Archive Table'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO