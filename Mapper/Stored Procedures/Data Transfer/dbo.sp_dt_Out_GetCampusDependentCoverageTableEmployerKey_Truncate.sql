SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate    Script Date: 4/5/2002 10:25:36 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusDependentCoverageTableEmployerKey_Truncate] (
											@intEmployersId int,
			     							@intJobsId int,
			     							@intFileLoadLogID int,
											@intPrintSQLOnly int = 0)
			     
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

			Hung Bui				5.0 Compatible 		04/02/2003
			
			Thuy Bui			10/22/2003	Modified
											Added code to pull DependentCoverageProductOption data
									
			Richard W Collins	08/23/2005	Modified
											Replaced TRUNC. with DELETE FROM and added Debug Print Parameter
*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 		int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

/*Delete the old records first */
DELETE FROM DependentCoverageCampus
DELETE FROM DependentCoverageProductOptionCampus


/* Insert the Dependent Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.DependentCoverageCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[DependentCoveragesID],
				[CampusDependentCoveragesID],
				[DependentsID],
				[CampusDependentsID],
				[PersonsCoverageID],
				[CampusPersonsCoverageID],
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
				[ChangeFlag]
				)
		Select ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ',
				DC.[DependentCoveragesID],
				Null,
				DC.[DependentsID],
				Null,
				DC.[PersonsCoverageID],
				Null,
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
				Null
				'

		SELECT @varSql = @varSql + '
				FROM ' + @varLSPrefix + '[DependentCoverage] DC
					INNER JOIN ' + @varLSPrefix + '[Dependents] D ON DC.DependentsID = D.DependentsID
					INNER JOIN ' + @varLSPrefix + '[Persons] P ON D.PersonsID = P.PersonsID
					INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
					INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
				WHERE 	D.IsBeneficiary <> 4 
				AND 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
				AND		EL.LocationFlag = 0'


		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)			
			
    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 1
         		GOTO ERRHANDLER
      		END


/* Insert the DependentCoverageProductOption Records from the Campus into the Clone (This Database) */
SELECT @varSql = '
		INSERT INTO dbo.DependentCoverageProductOptionCampus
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
		Select ' + 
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
				FROM ' + @varLSPrefix + '[DependentCoverageProductOption] DCPO
					INNER JOIN ' + @varLSPrefix + '[Dependents] 		AS D ON D.DependentsID = DCPO.DependentsID
					INNER JOIN ' + @varLSPrefix + '[Persons] 			AS P ON D.PersonsID = P.PersonsID
					INNER JOIN ' + @varLSPrefix + '[EmployersLocation] 	AS EL ON P.EmployersLocationID = EL.EmployersLocationID
					INNER JOIN ' + @varLSPrefix + '[Employers] 			AS E ON EL.EmployersID = E.EmployersID
				WHERE 	D.IsBeneficiary != 4 
				AND 	E.EmployerKey = ''' + CAST(@intEmployersID AS varchar) + '''
				AND		EL.LocationFlag = 0'


		If (@intPrintSQLOnly = 1)
			PRINT (@varSql)
		ELSE
			EXEC (@varSql)		
			
    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 2
         		GOTO ERRHANDLER
      		END


ERRHANDLER:
   	IF @intErrNo = 1
		BEGIN
	     		RAISERROR('New records could not be inserted into DependentCoverageCAMPUS table.', 16, 1)
   		END

   	IF @intErrNo = 2
		BEGIN
	     		RAISERROR('New records could not be inserted into DependentCoverageProductOptionCAMPUS table.', 16, 1)
   		END

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

