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

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_TrackChanges_BAFF_Coverage_Options_Standard]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_TrackChanges_BAFF_Coverage_Options_Standard]
GO

CREATE PROCEDURE [dbo].[sp_TrackChanges_BAFF_Coverage_Options_Standard]
		(	
			@intEmployersID as int,
			@intJobsID 		as int,
			@intTestMode 	as int,
			@intLogLoadID	as int
		)
								
AS

/******************************************************************
Purpose :   This Proc will Determine Changes for BAFF Coverage Records


Inputs  :   EmployersID
			JobID
			intTestMode
			intLogLoadID
		
Returns :   None

Authors	:	Christopher Richards		2/18/2002

History:	Hung Bui					03/24/2003

			Thuy Bui					06/14/2005	5.5
*******************************************************************/
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID	int
	DECLARE	@intTestMode	int
	DECLARE	@intLogLoadID	int
	
	SET 	@intEmployersID = xxx
	SET 	@intJobsID 		= xxx
	SET		@intTestMode 	= 1
	SET		@intLogLoadID 	= -1
*/

SET NOCOUNT ON


/*******************************************************
Delete the Old Tables
*******************************************************/
DELETE
FROM	DataOutBAFFEmployeeTerminationCoverage
WHERE	mapJobsID = @intJobsID


DELETE
FROM	DataOutBAFFDependentTerminationCoverage
WHERE	mapJobsID = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	
	
/**********************************************************************************************	
		DataOutBAFFEmployeeTerminationCoverage
**********************************************************************************************/
INSERT	INTO DataOutBAFFEmployeeTerminationCoverage
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordID],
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
		[PayPeriodCostPosttax],
		[MonthlyCostPosttax],
		[TaxFlag],
		[ConfirmationFlag],
		[ConfirmationDateTime],
		[PseudoSSN],
		[EmployeeGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[BillingCode],
		[PriorMonthCoverage],
		[TerminationAssignmentDate],
		[OriginalVolume],
		[VolumeAge],
		[Credits],
		[PaidThroughDate],
		[ErrorFlag],
		[ActionFlag] 
		)
		SELECT	ADO.[mapEmployersID],
				ADO.[mapJobsID],
				@intLogLoadID,		--ADO.[mapFileLoadLogID],
				ADO.[RecordID],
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
				ISNULL(ADO.[CoverageEndDate], DATEADD(dd, -1, CAST(DO.CoverageBeginDate as datetime))) as CoverageEndDate,	--ADO.[CoverageEndDate],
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
				ADO.[PayPeriodCostPosttax],
				ADO.[MonthlyCostPosttax],
				ADO.[TaxFlag],
				ADO.[ConfirmationFlag],
				ADO.[ConfirmationDateTime],
				ADO.[PseudoSSN],
				ADO.[PersonsMapperID],													--[EmployeeGUID],
				ADO.[EstPCP1Patient],													--[EstPCP1Patient],
				ADO.[EstPCP2Patient],													--[EstPCP2Patient],
				ADO.[AssignmentDate],													--[AssignmentDate],
				ADO.[BillingCode],														--[BillingCode],
				ADO.[PriorMonthCoverage],												--[PriorMonthCoverage],
				ADO.[TerminationAssignmentDate],										--[TerminationAssignmentDate],
				ADO.[OriginalVolume],                                               	-- [OriginalVolume]
				ADO.[VolumeAge],                                                    	-- [VolumeAge]
				ADO.[Credits],                                                      	-- [Credits]
				ADO.[PaidThroughDate],                                              	-- [PaidThroughDate]
				ADO.[ErrorFlag],
				'T'			--ADO.[ActionFlag] 
		FROM	DataOutBAFFEmployeeCoverage DO
				INNER JOIN ArchiveDataOutBAFFEmployeeCoverage ADO	ON 	DO.mapJobsID 	= 	ADO.mapJobsID
																	AND	DO.MapperID		= 	ADO.MapperID
																	AND	DO.ProductsID 	= 	ADO.ProductsID
																	AND DO.OptionsID 	!= 	ADO.OptionsID
		WHERE 	DO.mapJobsID = @intJobsID
		AND		(
					ISNULL(ADO.ActionFlag, '') 	!= 	'T'	OR	
					ADO.ActionFlag IS NULL
				)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END


--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFEmployeeTerminationCoverage', 'CoverageEndDate',	101


IF @intTestMode = 0
	BEGIN
		--Insert the New Record into the History Table
		INSERT	INTO ArchiveDataOutBAFFEmployeeCoverageHistory

		SELECT	ADO.*
		FROM	ArchiveDataOutBAFFEmployeeCoverage AS ADO
				INNER JOIN DataOutBAFFEmployeeTerminationCoverage AS ETC	ON 	ADO.mapJobsID 	=	ETC.mapJobsID
																			AND	ADO.MapperID	= 	ETC.MapperID
																			AND	ADO.ProductsID	= 	ETC.ProductsID
																			AND	ADO.OptionsID	= 	ETC.OptionsID
		WHERE	ETC.mapJobsID = @intJobsID
		AND		(
					ISNULL(ADO.ActionFlag, '') 	!= 	'T'	OR	
					ADO.ActionFlag IS NULL
				)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 4
				GOTO ERRORHANDLER
			END


		--Delete the Old Record from the Table
		DELETE	ADO
		FROM	ArchiveDataOutBAFFEmployeeCoverage AS ADO
				INNER JOIN DataOutBAFFEmployeeTerminationCoverage AS ETC	ON 	ADO.mapJobsID 	= 	ETC.mapJobsID
																			AND	ADO.MapperID	= 	ETC.MapperID
																			AND	ADO.ProductsID	= 	ETC.ProductsID
																			AND	ADO.OptionsID	= 	ETC.OptionsID
		WHERE	ETC.mapJobsID = @intJobsID

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 5
				GOTO ERRORHANDLER
			END


		--Insert the Records into the ArchiveTerm'd Table
		INSERT	INTO ArchiveDataOutBAFFEmployeeTerminationCoverage
		
		SELECT	*
		FROM	DataOutBAFFEmployeeTerminationCoverage
		WHERE	mapJobsID = @intJobsID

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 6
				GOTO ERRORHANDLER
			END
	END


/**********************************************************************************************	
		DataOutBAFFDependentTerminationCoverage
**********************************************************************************************/
--Get the new Tables
INSERT	INTO DataOutBAFFDependentTerminationCoverage
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordID],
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
		[PseudoSSN],
		[ProductStartDate],
		[EmployeeGUID],
		[DependentGUID],
		[EstPCP1Patient],
		[EstPCP2Patient],
		[AssignmentDate],
		[PriorMonthCoverage],
		[TerminationAssignmentDate],
		[ErrorFlag],
		[ActionFlag] 
		)
		SELECT	
				ADC.[mapEmployersID],
				ADC.[mapJobsID],
				@intLogLoadID,		--Insert the LoadLogID
				ADC.[RecordID],
				ADC.[PersonsID],
				ADC.[PersonsMapperID],
				ADC.[DependentsMapperID],
				ADC.[MapperID],
				'TD',
				ADC.[ProductsID],
				ADC.[OptionsID],
				ADC.[DependentsID],
				ADC.[HasCOB],
				ADC.[CoverageBeginDate],
				ADC.[CoverageChangeDate],
				ISNULL(ADC.[CoverageEndDate], DATEADD(dd, -1, CAST(DC.CoverageBeginDate as datetime))) as CoverageEndDate,
				ADC.[COBRABeginDate],
				ADC.[COBRAEndDate],
				ADC.[COBRAPaidThruDate],
				ADC.[PCPName1],
				ADC.[PCPName2],
				ADC.[EmployerKey],
				ADC.[ElectionTypeName],
				ADC.[EventName],
				ADC.[EventDate],
				ADC.[CoverageCOBRAFlag],
				ADC.[OverageFlag],
				ADC.[DataChangeDate],
				ADC.[PseudoSSN],
				ADC.[ProductStartDate],
				ADC.[PersonsMapperID],													--[EmployeeGUID],
				ADC.[DependentsMapperID],												--[DependentGUID],
				ADC.[EstPCP1Patient],													--[EstPCP1Patient],
				ADC.[EstPCP2Patient],													--[EstPCP2Patient],
				ADC.[AssignmentDate],													--[AssignmentDate],
				ADC.[PriorMonthCoverage],												--[PriorMonthCoverage],
				ADC.[TerminationAssignmentDate],										--[TerminationAssignmentDate],
				ADC.[ErrorFlag],
				'T' 			--Insert the 'T' for a Terminated Record
		FROM	DataOutBAFFDependentCoverage AS DC
				INNER JOIN DataOutBAFFDependents AS D					ON 	DC.mapJobsID 			= 	D.mapJobsID
																		AND	DC.MapperID 			= 	D.MapperID
				INNER JOIN ArchiveDataOutBAFFDependents AS AD			ON	D.PersonsMapperID		= AD.PersonsMapperID
																		AND	D.DependentOrder		= AD.DependentOrder
				INNER JOIN ArchiveDataOutBAFFDependentCoverage AS ADC	ON	AD.mapJobsID			= ADC.mapJobsID
																		AND	AD.DependentsMapperID	= ADC.DependentsMapperID
		WHERE 	DC.mapJobsID = @intJobsID
		AND		DC.ProductsID = ADC.ProductsID
		AND 	DC.OptionsID <> ADC.OptionsID
		AND		(
					ISNULL(ADC.ActionFlag, '') <> 'T'	OR	
					ADC.ActionFlag IS NULL
				)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	

--Change the Date Format for the Records that were added
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutBAFFDependentTerminationCoverage', 'CoverageEndDate',	101


IF @intTestMode = 0
	BEGIN
		INSERT 	INTO ArchiveDataOutBAFFDependentCoverageHistory
		
		SELECT	ADO.*
		FROM	ArchiveDataOutBAFFDependentCoverage AS ADO
				INNER JOIN DataOutBAFFDependentTerminationCoverage AS DTC	ON 	ADO.mapJobsID 	= 	DTC.mapJobsID
																			AND	ADO.RecordID	= 	DTC.RecordID
		WHERE	DTC.mapJobsID = @intJobsID
		AND		(
					ISNULL(ADO.ActionFlag, '') <> 'T'	OR	
					ADO.ActionFlag IS NULL
				)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 8
				GOTO ERRORHANDLER
			END


		DELETE	ADO
		FROM	ArchiveDataOutBAFFDependentCoverage AS ADO
				INNER JOIN DataOutBAFFDependentTerminationCoverage AS DTC	ON 	ADO.mapJobsID 	= DTC.mapJobsID
																			AND	ADO.RecordID	= DTC.RecordID
		WHERE	DTC.mapJobsID = @intJobsID
		AND		(
					ISNULL(ADO.ActionFlag, '') <> 'T'	OR	
					ADO.ActionFlag IS NULL
				)

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		--Insert the Records into the ArchiveTerm'd Table
		INSERT	INTO ArchiveDataOutBAFFDependentTerminationCoverage
		
		SELECT	*
		FROM	DataOutBAFFDependentTerminationCoverage
		WHERE	mapJobsID = @intJobsID

		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END
	END


/*************************************************************************
Insert new records into the Archive Tables
*************************************************************************/
if @intTestMode = 0
	BEGIN
		--Insert the Person Records
		INSERT 	INTO ArchiveDataOutBAFFEmployees
		
		SELECT	P.*
		FROM	DataOutBAFFEmployees	P
				LEFT JOIN ArchiveDataOutBAFFEmployees AP	ON	P.mapJobsID		= 	AP.mapJobsID
															AND	P.MapperID		= 	AP.MapperID
		WHERE	P.mapJobsID = @intJobsID
		AND		AP.mapEmployersID IS NULL
		

		--Insert the Dependent Records
		INSERT 	INTO ArchiveDataOutBAFFDependents
		
		SELECT	D.*
		FROM	DataOutBAFFDependents	D
				LEFT JOIN ArchiveDataOutBAFFDependents AD	ON	D.mapJobsID			= 	AD.mapJobsID
															AND	D.PersonsMapperID	= 	AD.PersonsMapperID
															AND	D.DependentOrder	= 	AD.DependentOrder
		WHERE	D.mapJobsID = @intJobsID
		AND		AD.mapEmployersID IS NULL
		

		--Insert the PersonCoverage Records
		INSERT 	INTO ArchiveDataOutBAFFEmployeeCoverage
		
		SELECT	EC.*
		FROM	DataOutBAFFEmployeeCoverage	EC
				LEFT JOIN ArchiveDataOutBAFFEmployeeCoverage AEC	ON	EC.mapJobsID		= 	AEC.mapJobsID
																	AND	EC.PersonsMapperID	= 	AEC.PersonsMapperID
																	AND	EC.ProductsID		= 	AEC.ProductsID
		WHERE	EC.mapJobsID = @intJobsID
		AND		(
					AEC.mapEmployersID IS NULL	AND	
						(
							ISNULL(AEC.ActionFlag, '') <> 'T'	OR	
							AEC.ActionFlag IS NULL
						)
				)

		--Insert the Dependent Coverage Records
		INSERT 	INTO ArchiveDataOutBAFFDependentCoverage 
		
		SELECT 	DC.*
		FROM	DataOutBAFFDependentCoverage DC
				INNER JOIN DataOutBAFFDependents D					ON 	DC.mapJobsID 		= 	D.mapJobsID
																	AND	DC.MapperID 		= 	D.MapperID
				LEFT JOIN ArchiveDataOutBAFFDependents AD			ON	D.PersonsMapperID	= 	AD.PersonsMapperID
																	AND	D.DependentOrder	= 	AD.DependentOrder
				LEFT JOIN ArchiveDataOutBAFFDependentCoverage ADC	ON	AD.mapJobsID		= 	ADC.mapJobsID
																	AND	AD.MapperID			= 	ADC.MapperID
		WHERE 	DC.mapJobsID = @intJobsID
		AND		(
					ADC.mapEmployersID IS NULL	AND	
						(
							ISNULL(ADC.ActionFlag, '') <> 'T'	OR	
							ADC.ActionFlag IS NULL
						)
				)

	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a in this stored Proc'
			WHEN 2 THEN 'Could not Delete the TermCoverage Tables'
			WHEN 3 THEN 'Could not Insert the data into the Term Employee Coverage Table'
			WHEN 4 THEN 'Could not Insert the TE Records into the Archive TE History Table'
			WHEN 5 THEN 'Could not Delete the Archive EC Table'
			WHEN 6 THEN 'Could not Delete the records from the Archive TE Table'
			WHEN 7 THEN 'Could not Insert the data into to Data Out TD Table'
			WHEN 8 THEN 'Could not insert the records into the Archive DC History Table'
			WHEN 9 THEN 'Could not Delete the Archive DC Table'
			WHEN 10 THEN 'Could not Insert the data into the ARchive TD Table'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') + '::' + ISNULL(CAST(@intError as varchar),'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


GO