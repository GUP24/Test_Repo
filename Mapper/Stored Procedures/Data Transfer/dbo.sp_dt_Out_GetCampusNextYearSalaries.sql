SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusNextYearSalaries]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusNextYearSalaries]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusNextYearSalaries] 
	(	
		@intEmployersId 	int,
		@intJobsId 			int,
		@intFileLoadLogID 	int,
		@intPrintSQLOnly 	int = 0
	)
			     
/******************************************************************
Purpose :   This will move the NextYearSalaries Information from Campus to this database
			It will
				1.  Delete the Tables that are going to be loaded
				2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Thuy Bui 				Created				10/27/2005
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

DECLARE @intErrNo 			int
DECLARE @varSql				nvarchar(4000)	/* Store SQL string to execute */
DECLARE @intNextYearMode	int
DECLARE	@varBenCvgPer		varchar(100)
DECLARE	@varLSPrefix		varchar(255)


/*
DECLARE	@intEmployersId 	int,
		@intJobsId 			int,
		@intFileLoadLogID 	int,
		@intPrintSQLOnly 	int

SELECT	@intEmployersId 	= xxx,
		@intJobsId 			= xxx,
		@intFileLoadLogID 	= -1,
		@intPrintSQLOnly 	= 1
*/

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

/*Delete the old records first */
DELETE FROM NextYearSalariesCampus


/* Insert the NextYearSalariesCampus Records from the Campus into the Clone (This Database) */
SELECT @varSql = N'
	INSERT	INTO NextYearSalariesCampus
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[PersonsID],
			[CampusPersonsID],
			[PayCycleID],
			[EmployersID],
			[Salary1Value],
			[Salary2Value],
			[Salary3Value],
			[Salary4Value],
			[Salary5Value],
			[Salary6Value],
			[Salary7Value],
			[EmployerKey],
			[DataChangeDate],
			[AuditLogonID],
			[ChangeFlag]
			)
			(
			SELECT 	DISTINCT ' +
					CONVERT(varchar, @intEmployersID) + ', ' + 
					CONVERT(varchar, @intJobsID) + ', ' +
					CONVERT(varchar, @intFileLoadLogID) + ',
					NS.[PersonsID],                                                    	-- [PersonsID]
					NS.[PersonsID],                                              		-- [CampusPersonsID]
					NS.[PayCycleID],                                                   	-- [PayCycleID]
					NS.[EmployersID],                                                  	-- [EmployersID]
					NS.[Salary1Value],                                                 	-- [Salary1Value]
					NS.[Salary2Value],                                                 	-- [Salary2Value]
					NS.[Salary3Value],                                                 	-- [Salary3Value]
					NS.[Salary4Value],                                                 	-- [Salary4Value]
					NS.[Salary5Value],                                                 	-- [Salary5Value]
					NS.[Salary6Value],                                                	-- [Salary6Value]
					NS.[Salary7Value],                                                	-- [Salary7Value]
					NS.[EmployerKey],                                                 	-- [EmployerKey]
					NS.[DataChangeDate],                                              	-- [DataChangeDate]
					NS.[AuditLogonID],                                                	-- [AuditLogonID]
					NULL			                                                  	-- [ChangeFlag]
			FROM 	' + @varLSPrefix + '[Employers]	AS E
					INNER JOIN ' + @varLSPrefix + '[Persons] AS P				ON 	P.[EmployersID] 			= 	E.[EmployersID]
					INNER JOIN ' + @varLSPrefix + '[EmployersLocation] AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
																				AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
																				AND	EL.[LocationFlag] 			= 	0
					INNER JOIN' + @varLSPrefix + '[NextYearSalaries] AS NS		ON	NS.[EmployersID]			= 	P.[EmployersID]
																				AND	NS.[PersonsID]				= 	P.[PersonsID]
			WHERE 	E.[EmployerKey] = ''' + CAST(@intEmployersID AS varchar) + '''
			)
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
		     RAISERROR('New records could not be inserted into NextYearSalariesCampus table.', 16, 1)
   		END

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

