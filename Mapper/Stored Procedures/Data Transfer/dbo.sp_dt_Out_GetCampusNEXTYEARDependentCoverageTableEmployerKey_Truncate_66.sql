CREATE procedure stage.sp_dt_Out_GetCampusNEXTYEARDependentCoverageTableEmployerKey_Truncate_66 
		(
			@intEmployersId 	int,
			@intJobsId 			int,
			@intFileLoadLogID 	int
		)
			     
/******************************************************************
Purpose :   This will move the Dependent Coverage Information from Campus to this database
			It will
			1.  Deletes the Table that is going to be loaded
			2.  Load the Info from the Campus based on EmployersID
Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None
Authors :	Christopher Richards	Created
			Hung Bui		Modified	07/17/2001
						1) Dropped LinkedServer
						2) Add LinkedServer
						3) Using variable names for ServerName, DatabaseName, UserName,
							and Password
			Christopher Richards	Modified	07/26/2001
						--Reads the Direction of the Load
						to grab the Source or Dest Server
						--Changed the Delete statement of the
						mapperCampus Tables so that just
						the records for the mapEmployersID 
						and mapJobs ID are Deleted
			Christopher Richards 	4.5 Compatible 		7/18/2002
			Hung Bui				5.0 Compatible 		03/12/2003
			
			Thuy Bui	10/28/2003	Modified
									Added code to pull DependentCoverageProductOption data
			Thuy Bui	06/09/2005	6.6 Compatible 		
*******************************************************************/
AS
SET NOCOUNT ON
DECLARE @intErrNo 		int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)
/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
/*Delete the old records first */
TRUNCATE TABLE DependentCoverageCampus
/*
DELETE
FROM	DependentCoverageCampus
WHERE	[mapJobsID] = @intJobsID
*/
/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = '
	INSERT 	INTO dbo.DependentCoverageCampus
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentCoveragesID],
			[DependentsID],
			[PersonsCoverageID],
			[EmployersID],
			[ProductStartDate],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[TerminationAssignmentDate],
			[PseudoSSN],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[EstPCP1Patient],
			[EstPCP2Patient],
			[AssignmentDate],
			[OverageCoverageFlag],
			[PriorCoverageMonth],
			[ReasonID],
			[ReasonText],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[eeCoverageLevelsID],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate]
			)
	SELECT ' + 
			CONVERT(varchar, @intEmployersID) + ',' + 
			CONVERT(varchar, @intJobsID) + ',' + 
			CONVERT(varchar, @intFileLoadLogID) + ',
			DC.[DependentCoveragesID],
			DC.[DependentsID],
			DC.[PersonsCoverageID],
			DC.[EmployersID],
			DC.[ProductStartDate],
			DC.[CoverageBeginDate],
			DC.[CoverageChangeDate],
			DC.[CoverageEndDate],
			DC.[TerminationAssignmentDate],
			DC.[PseudoSSN],
			DC.[eeElectionTypeID],
			DC.[eeEventID],
			DC.[EventDate],
			DC.[PCPName1],
			DC.[PCPName2],
			DC.[EstPCP1Patient],
			DC.[EstPCP2Patient],
			DC.[AssignmentDate],
			DC.[OverageCoverageFlag],
			DC.[PriorCoverageMonth],
			DC.[ReasonID],
			DC.[ReasonText],
			DC.[EmployerKey],
			DC.[DataChangeDate],
			DC.[AuditLogonID],
			DC.[eeCoverageLevelsID],
			DC.[CarrierStartDate],
			DC.[CarrierTerminationDate],
			DC.[ProdOptCovTerminationDate]
			'
SELECT @varSql = @varSql + '
	FROM 	' + @varLSPrefix + '[NextYearDependentCoverage] DC
			INNER JOIN ' + @varLSPrefix + '[Dependents] D 			ON 	D.EmployersID 			= 	DC.EmployersID
																	AND	D.DependentsID 			= 	DC.DependentsID
			INNER JOIN ' + @varLSPrefix + '[Persons] P 				ON 	P.EmployersID 			= 	D.EmployersID
																	AND	P.PersonsID 			= 	D.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 	ON 	EL.EmployersID 			= 	P.EmployersID
																	AND	EL.EmployersLocationID 	= 	P.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E 			ON 	E.EmployersID 			= 	EL.EmployersID
	WHERE 	D.IsBeneficiary != 4 
	AND 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0
	'
EXEC(@varSql)			
/*Delete the old records first */
TRUNCATE TABLE DependentCoverageProductOptionCampus
/*
DELETE
FROM	DependentCoverageProductOptionCampus
WHERE	[mapJobsID] = @intJobsID
*/
/* Insert the DependentCoverageProductOption Records from the Campus into the Clone (This Database) */
SELECT @varSql = '
	INSERT 	INTO [dbo].[DependentCoverageProductOptionCampus]
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[DependentsID],
			[DependentCoveragesID],
			[ProductsID],
			[OptionsID],
			[CoverageEndDate],
			[DepCovDataChangeDate],
			[DataChangeDate],
			[ChangeFlag]
			)
	SELECT ' + 
			CONVERT(varchar, @intEmployersID) + ',' + 
			CONVERT(varchar, @intJobsID) + ',' + 
			CONVERT(varchar, @intFileLoadLogID) + ',
			DCPO.[DependentsID],
			DCPO.[DependentCoveragesID],
			DCPO.[ProductsID],
			DCPO.[OptionsID],
			DCPO.[CoverageEndDate],
			DCPO.[DepCovDataChangeDate],
			DCPO.[DataChangeDate],
			Null
			'
SELECT @varSql = @varSql + '
	FROM 	' + @varLSPrefix + '[DependentCoverageProductOption] DCPO
			INNER JOIN ' + @varLSPrefix + '[Dependents] 		AS D 	ON 	D.DependentsID 			= 	DCPO.DependentsID
			INNER JOIN ' + @varLSPrefix + '[Persons] 			AS P 	ON 	P.EmployersID 			= 	D.EmployersID
																		AND	P.PersonsID 			= 	D.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] 	AS EL 	ON 	EL.EmployersID 			= 	P.EmployersID
																		AND	EL.EmployersLocationID 	= 	P.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] 			AS E 	ON 	EL.EmployersID 			= 	E.EmployersID
	WHERE 	D.IsBeneficiary != 4 
	AND 	E.EmployerKey = ''' + CAST(@intEmployersID AS varchar) + '''
	AND		EL.LocationFlag = 0
	'
EXEC(@varSql)			
IF @@ERROR <> 0 
	BEGIN
		SELECT @intErrNo  = 0
		GOTO ERRHANDLER
	END
ERRHANDLER:
   	IF @intErrNo = 0
		BEGIN
	     		RAISERROR('New records could not be inserted into DependentCoverageCAMPUS table.', 16, 1)
   		END


go
dba.stagetodbo
go
