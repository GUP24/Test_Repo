SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusPersonTable_PNM    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusPersonTable_PNM]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusPersonTable_PNM]
GO


CREATE procedure [dbo].[sp_dt_Out_GetCampusPersonTable_PNM]
	@mapEmployersId 	int,
	@mapJobsId 		int,
	@mapFileLoadLogID 	int
			     
/******************************************************************
Purpose :   This will move the information from Campus to this database
		It will
		1.  Deletes the Table that is going to be loaded
		2.  Load the Info from the Campus based on EmployersID

Inputs  :   	EmployersId		@mapEmployersId 
		JobID			@mapJobsId 
		The Current LoadLogID	@mapFileLoadLogID 
		
Returns :   	None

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
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

DECLARE @intErrNo 		int
DECLARE @varServerName 		varchar(255)
DECLARE @varDatabaseName 	varchar(255)
DECLARE @intCurrentDatabase 	int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE @intServerAddressesID	int
DECLARE @intNewEmpID 	int

EXEC sp_get_Migrated_EmployersID @mapEmployersId,  @mapJobsID, @intNewEmpID OUTPUT

-- If that company has not been migrated, use the original employers id
IF @intNewEmpID = 0 OR @intNewEmpID IS NULL
	SET @intNewEmpID = @mapEmployersId

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT, @varServerName OUTPUT, @varDatabaseName OUTPUT, @intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/*Delete the old records first */
DELETE
FROM 		PersonsCampus 
WHERE 	mapEmployersID = @mapEmployersId
OR		mapEmployersID = @intNewEmpID
-- AND		mapJobsID = @mapJobsID


/* Insert the Persons Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.PersonsCampus(MapEmployersID, 
				MapJobsID, 
				MapFileLoadLogID, 
				PersonsID, 
				EmployersLocationID, 
				eeSalutationID,
				FirstName, 
				MiddleName, 
				LastName, 
				eeGenderID, 
				SSN, 
				TaxID, 
				DateOfBirth, 
				eeMaritalStatusID, 
				Title, 
				Address , 
				Address2 , 
				City, 
				State, 
				Zip, 
				HomePhone, 
				WorkPhone, 
				CellularPhone, 
				Fax , 
				Email, 
				eeClassID, 
				eePersonStatusID, 
				HireDate, 
				AdjustedHireDate, 
				TerminationDate, 
				LastTerminationDate, 
				RetirementDate , 
				LeaveofAbsenceDate , 
				DeathDate , 
				ClassDate, 
				UserName, 
				LogonID, 
				PayCycleID, 
				EmployerKey, 
				OrgField1ID, 
				OrgField2ID, 
				OrgField3ID, 
				OrgField4ID, 
				OrgField5ID, 
				OrgField6ID, 
				OrgField7ID, 
				OrgField8ID, 
				OrgField9ID, 
				Salary1Value, 
				Salary2Value, 
				Salary3Value, 
				OrgDate1, 
				OrgDate2, 
				OrgDate3, 
				OrgDate4, 
				OrgDate5,
				updateNum, 
				COBRAFlag, 
				DataChangeDate, 
				AuditLogonID)
	SELECT ' + CONVERT(varchar(5), @mapEmployersID) + ',' + char(13) +
		--CONVERT(varchar(5), @mapJobsID) + ',' + char(13) +
		' -1, ' + char(13) + 
		CONVERT(varchar(5), @mapFileLoadLogID) + ',' + char(13) +
		'PersonsID, 
		P.EmployersLocationID, 
		eeSalutationID, 
		FirstName, 
		MiddleName, 
		LastName, 
		eeGenderID, 
		SSN, 
		TaxID, 
		DateOfBirth, 
		eeMaritalStatusID, 
		Title, 
		P.Address, 
		P.Address2 , 
		P.City, 
		P.State, 
		P.Zip, 
		HomePhone, 
		WorkPhone, 
		CellularPhone, 
		P.Fax, 
		Email, 
		eeClassID, 
		eePersonStatusID, 
		HireDate, 
		AdjustedHireDate,
		TerminationDate, 
		LastTerminationDate, 
		RetirementDate, 
		LeaveofAbsenceDate, 
		DeathDate, 
		ClassDate, 
		UserName, 
		LogonID, 
		PayCycleID, 
		P.EmployerKey, 
		OrgField1ID, 
		OrgField2ID, 
		OrgField3ID, 
		OrgField4ID, 
		OrgField5ID, 
		OrgField6ID, 
		OrgField7ID, 
		OrgField8ID, 
		OrgField9ID, 
		Salary1Value, 
		Salary2Value, 
		Salary3Value, 
		OrgDate1,
		OrgDate2, 
		OrgDate3, 
		OrgDate4, 
		OrgDate5, 
		updateNum, 
		COBRAFlag, 
		P.DataChangeDate, 
		P.AuditLogonID'

	SELECT @varSql = @varSql + char(13) +
--		'FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons_PNM] P INNER JOIN ' + char(13) +
		'FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] AS P ' + char(13) +
		char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID ' + char(13) +
		'WHERE EL.EmployersID = ' + CAST(@intNewEmpID AS varchar)

	-- PRINT @varSql
	EXEC(@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         			SELECT @intErrNo  = 0
		         	GOTO ERRHANDLER
	      	END

RETURN

ERRHANDLER:

   	IF @intErrNo = 0
		BEGIN		
			RAISERROR('New records could not be inserted into PERSONSCAMPUS table.', 16, 1)
   		END

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

