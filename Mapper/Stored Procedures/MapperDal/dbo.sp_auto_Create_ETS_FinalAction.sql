Create Procedure stage.sp_auto_Create_ETS_FinalAction
(
	@intClientID int,
	@intNewClientID int,
	@varNewClientName varchar(50),
	@varSafeClientName varchar(50),
	@varFileNamePrefix varchar(255),
	@varFileName varchar(255),
	@varFileNameSuffix varchar(255),
	@varFileNameFormat varchar(255),
	@xmlPolicies xml,
	@intTemplateJobID int,
	@intNewJobID int = NULL Output
)

As
Begin
	/*************************************************************************
	Purpose : Creates an ETS Final Action Interface

	Created : 11-Nov-2019

	History :

	*************************************************************************/
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @intTemplateEmpID int = 99999

	Begin Tran

	Begin Try

		If (@intClientID Is Null)
		Begin
			If @varNewClientName Is Null
				RaisError('Not enough information provided - the ETS ClientID or Client Name was not provided!', 16, 1)

			/*********************************************************************
			Create New Employer
			*********************************************************************/
			Exec sp_get_New_Employer_For_Business_Area	@intBusinessAreaID = 3,
														@varEmployerName = @varNewClientName,
														@intSourceExternalID = @intNewClientID,
														@varExcludeEmpList = '24,68,99999',
														@intNewEmployerID = @intClientID Output
		End


		/*************************************************************************
		Copy Template Job
		*************************************************************************/
		Exec sp_auto_CopyJob @intTemplateEmpID, @intTemplateJobID, @intClientID, @intNewJobID Output

		/*************************************************************************
		Update FileCreator
		*************************************************************************/

		Update mfc
			Set	FileNamePrefix = @varFileNamePrefix,
				FileName = @varFileName,
				FileNameSuffix = @varFileNameSuffix,
				FileDirectory = Replace(FileDirectory,'?',@varSafeClientName),
				DataChangeDate = GetDate(),
				AuditLogonID = SUSER_SNAME()
		From mapFileCreator mfc
		Where mapJobsID = @intNewJobID

		/*************************************************************************
		Update mapJobsRegistry StaticFileName (if applicable)
		*************************************************************************/
		If (IsNumeric(@varFileNameFormat) = 1) and @varFileNameFormat <> -1
		Begin
			Exec sp_Update_Job_Registry_Value @intNewJobID, 'StaticFileName', @varFileNameFormat
		End

		/*************************************************************************
		Update ETS - Policy Config
		*************************************************************************/
		Insert Into mapJobETSPolicy (
			mapJobID,
			PolicyNumber,
			ReportingPeriodFrequency,
			ReportingPeriodLength,
			ReportingPeriodEndOffSetFromRunDate,
			ReportingPeriodEnd,
			ReportingPeriodStart,
			Active)
		Select
			@intNewJobID,
			tbl.col.value('@PolicyID[1]', 'varchar(20)'),
			2,
			1,
			-1,
			NULL,
			NULL,
			1
		From @xmlPolicies.nodes('/rows/row') tbl(col)

		/*************************************************************************
		Update Job Name
		*************************************************************************/
		Update mapJobs
			Set JobName = IsNull (@varNewClientName,@varSafeClientName) + ' ETS EOI01'
		Where mapJobsID = @intNewJobID

	End Try

	Begin Catch
		--Get the SP Name
		Set @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		If @@TranCOUNT > 0
		Rollback Transaction

		RaisError(@varMessage, 16, 1)
	End Catch

	If @@TranCOUNT > 0
	Commit Transaction
End
Go

Exec dba.stagetodbo
go