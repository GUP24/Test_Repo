Create Procedure stage.sp_auto_Create_VB_Billing_FTP (
	@intClientID int,
	@varNewClientName varchar(50),
	@varSafeClientName varchar(50),
	@varFileNamePrefix varchar(255),
	@varFileName varchar(255),
	@varFileNameSuffix varchar(255),
	@varInternalFileDestination varchar(4000),
	@varExternalFileDestination varchar(4000),
	@ChangeFileDestination varchar(4000),
	@intNewJobID int = NULL output)

As Begin

	/*************************************************************************
	Purpose :	Creates a VB Billing V01 interface
	Created :	29-Jul-2020
	History :	
	*************************************************************************/
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)
	Declare @intTemplateEmpID int = 99999
	Declare @intTemplateJobID int = 4367

	Begin Transaction

	Begin Try

		Select
			@intClientID  = E.mapEmployersId
		From mapjobs J
		Inner join mapemployers E
			On	E.mapEmployersId = J.mapEmployersId 
			And E.EmployerName = @varNewClientName
		Where 
			j.mapjobsid = (Select Max (mapJobsId) From mapJobs)
			And @intClientID Is Null
		
		/*************************************************************************
		 Copy Template Job
		*************************************************************************/
		Exec sp_auto_CopyJob @intTemplateEmpID, @intTemplateJobID, @intClientID, @intNewJobID output

		/******************************************************************
		  Clean Up Business Rule Names
		*******************************************************************/
		Update mbr
			Set RuleName = Replace(RuleName,'COPY OF ','')
		From mapBusinessRules mbr
		Where	mapJobsID = @intNewJobID
			And	RuleName LIKE 'COPY OF %'

		/*************************************************************************
		 Update Job Name
		*************************************************************************/
		Update mapJobs
			Set JobName = @varNewClientName + ' - VB File FTP'
		Where mapJobsID = @intNewJobID
/*
		/*************************************************************************
		 Update File Load Locations
		*************************************************************************/
		Update mapFileLoadLocations
			Set FileDirectory = Replace (FileDirectory,'?ClientName?',@varSafeClientName),
				FileArchiveDirectory = Replace (FileArchiveDirectory,'?ClientName?',@varSafeClientName)
		From mapFileLoadLocations
		Where mapJobsID = @intNewJobID
*/
		/*************************************************************************
		 Update FTP
		*************************************************************************/
		Update FTP
			Set	URL = @ChangeFileDestination,
				Description = Replace (FTPT.Description,'?ClientName?',@varSafeClientName),
				Path = '',
				GetFileName = IsNull (@varFileNamePrefix,'') + IsNull (@varFileName,'') + IsNull (@varFileNameSuffix,'')
		From mapjobsftp FTP
		Inner Join mapjobsftp FTPT
			On FTPT.mapJobsId = @intTemplateJobID
		Where FTP.mapJobsID = @intNewJobID

	End Try

	Begin Catch
		--Get the SP Name From the SysObjects Table
		Select @varSPName = Name From SysObjects Where ID = @@PROCID

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		If @@TRANCOUNT > 0
			Rollback Transaction

		RaisError(@varMessage, 16, 1)

	End Catch

	If @@TRANCOUNT > 0
		Commit Transaction;

End
Go

Exec dba.StageToDbo
Go



