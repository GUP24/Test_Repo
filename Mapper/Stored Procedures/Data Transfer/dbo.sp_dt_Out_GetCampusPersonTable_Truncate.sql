SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusPersonTable_Truncate    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusPersonTable_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusPersonTable_Truncate]
GO



CREATE procedure [dbo].[sp_dt_Out_GetCampusPersonTable_Truncate](@mapEmployersId int,
			     				@mapJobsId int,
			     				@mapFileLoadLogID int,
								@intPrintSQLOnly int = 0)
			     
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
					
		Richard W Collins		Modified	08/23/2005
		Replaced TRUNC. with DELETE FROM and added Debug Print Parameter
*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 		int
DECLARE @varServerName 		varchar(255)
DECLARE @varDatabaseName 	varchar(255)
DECLARE @varUserName 		varchar(255)
DECLARE @varPassword 		varchar(255)
DECLARE @intCurrentDatabase 	int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE @varProv		varchar(255)	/* Store LinkedServer Provider Name */
DECLARE @varProvider		varchar(255)	/* Store LinkedServer Provider string */
DECLARE @intSourceServerID	int
DECLARE @intDestServerID	int
DECLARE @intServerID		int
DECLARE @varDirection		varchar(10)
DECLARE @intServerAddressesID	int

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT ,@varServerName OUTPUT,@varDatabaseName OUTPUT,@intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/*Delete the old records first */
DELETE FROM PersonsCampus 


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
				NbOfPayChecks, 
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
	SELECT ' + CONVERT(varchar(5), @mapEmployersID) + ',' + char(10) + char(13) +
		--CONVERT(varchar(5), @mapJobsID) + ',' + char(10) + char(13) +
		' -1, ' + 
		CONVERT(varchar(5), @mapFileLoadLogID) + ',' + char(10) + char(13) +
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

	SELECT @varSql = @varSql + char(10) + char(13) +
		char(9) + char(9) +'FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] P INNER JOIN ' + char(10) + char(13) +
		char(9) + char(9) + char(9) + '[' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] EL ' + char(10) + char(13) +
		char(9) + char(9) + char(9) + 'ON P.EmployersLocationID = EL.EmployersLocationID ' + char(10) + char(13) +
		char(9) + char(9) + 'WHERE EL.EmployersID = ' + CONVERT(varchar(5), @mapEmployersID)

	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
		         GOTO ERRHANDLER
      	END


ERRHANDLER:

   	IF @intErrNo = 0
		BEGIN		
		     RAISERROR('New records could not be inserted into PERSONSCAMPUS table.', 16, 1)
   		END


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

