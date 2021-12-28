SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTableEmployerKey_Truncate    Script Date: 4/5/2002 10:25:35 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTableEmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTableEmployerKey_Truncate]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTableEmployerKey_Truncate] (	
													@intEmployersId int,
													@intJobsId int,
								     				@intFileLoadLogID int,
								     				@intPrintSQLOnly int = 0)
			     
/******************************************************************
Purpose :   This will move the BeneficiaryCoveragePercents Information from Campus to this database
			It will
				1.  Delete the Tables that are going to be loaded
				2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui 				Created				08/31/2001

			Christopher Richards	4.0 Compatible
			
			Christopher Richards 	4.5 Compatible 		7/18/2002
			
			Hung Bui				Modified			12/03/2002
									Added code to get records with DependentsID = 0
									
			Richard Collins			Modified			08/23/2005
									Added Debug Print Parameter
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

DECLARE @intErrNo 			int
DECLARE @varSql				nvarchar(4000)	/* Store SQL string to execute */
DECLARE @intNextYearMode	int
DECLARE	@varBenCvgPer		varchar(100)
DECLARE	@varLSPrefix		varchar(255)

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

/*Delete the old records first */
DELETE FROM BeneficiaryCoveragePercentsCampus

/*Get the Next Year Mode ID */
SELECT 	@intNextYearMode = NextYearMode
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID


--See what Table we should be working off of
IF	@intNextYearMode = 1
	SET	@varBenCvgPer = 'NextYearBenCvgPer'
ELSE
	SET	@varBenCvgPer = 'BeneficiaryCoveragePercents'



/* Insert the BeneficiaryCoveragePercentsCampus Records from the Campus into the Clone (This Database) */
SELECT @varSql = N'
	INSERT 	INTO dbo.BeneficiaryCoveragePercentsCampus
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PersonsID],
			[CampusPersonsID],
			[DependentsID],
			[CampusDependentsID],
			[ProductsID],
			[EmployersID],
			[IsPrimary],
			[Percentage],
			[AssignmentDate],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
	SELECT 	' + 
			CONVERT(varchar, @intEmployersID) + ', ' + 
			CONVERT(varchar, @intJobsID) + ', ' +
			CONVERT(varchar, @intFileLoadLogID) + ',
			BCP.[PersonsID],
			Null,
			BCP.[DependentsID],
			Null,
			BCP.[ProductsID],
			BCP.[EmployersID],
			BCP.[IsPrimary],
			BCP.[Percentage],
			BCP.[AssignmentDate],
			BCP.[EmployerKey],
			BCP.[DataChangeDate],
			BCP.[AuditLogonID],
			Null
	FROM 	' + @varLSPrefix + '[Dependents] D
			INNER JOIN ' + @varLSPrefix + '[' + @varBenCvgPer + '] BCP ON D.DependentsID = BCP.DependentsID
			INNER JOIN ' + @varLSPrefix + '[Persons] P ON D.PersonsID = P.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
	WHERE 	D.IsBeneficiary <> 4 
	AND		BCP.IsPrimary != 2
	AND 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0

	UNION
	
	SELECT 	' + 
			CONVERT(varchar, @intEmployersID) + ', ' + 
			CONVERT(varchar, @intJobsID) + ', ' +
			CONVERT(varchar, @intFileLoadLogID) + ',
			BCP.[PersonsID],
			Null,
			BCP.[DependentsID],
			Null,
			BCP.[ProductsID],
			BCP.[EmployersID],
			BCP.[IsPrimary],
			BCP.[Percentage],
			BCP.[AssignmentDate],
			BCP.[EmployerKey],
			BCP.[DataChangeDate],
			BCP.[AuditLogonID],
			Null
	FROM 	' + @varLSPrefix + '[Persons] P 
			INNER JOIN ' + @varLSPrefix + '[' + @varBenCvgPer + '] BCP ON BCP.PersonsID = P.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
	WHERE 	BCP.IsPrimary != 2
	AND 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0
	AND		BCP.DependentsID = 0
	'
			
	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC sp_executesql @varSql

    IF @@ERROR <> 0 
    	BEGIN
       		SELECT @intErrNo  = 1
   			GOTO ERRHANDLER
   		END

RETURN

ERRHANDLER:
	IF @intErrNo = 1
		BEGIN
		     RAISERROR('New records could not be inserted into BeneficiaryCoveragePercentsCampus table.', 16, 1)
   		END

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

