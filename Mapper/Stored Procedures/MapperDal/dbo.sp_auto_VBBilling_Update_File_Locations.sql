Create Procedure stage.sp_auto_VBBilling_Update_File_Locations (
	@intJobID int,
	@varInternalFileDestination varchar(4000),
	@varExternalFileDestination varchar(4000))

As Begin

	/*************************************************************************
	Purpose :	Updates File Locations Fro VB Billing Jobs
	Created :	22-Mar-2021
	History :	
	*************************************************************************/
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Begin Transaction

	Begin Try

		/*************************************************************************
		 Update File Load Locations
		*************************************************************************/
		Update mapFileLoadLocations
			Set FileDirectory = @varInternalFileDestination,
				FileArchiveDirectory = @varExternalFileDestination
		Where mapJobsID = @intJobID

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



