Create Procedure stage.sp_Sync_Select_mapJobZip (
	@intEmployersID as int,
	@intJobsID as int)

As

Begin
/******************************************************************
Purpose : This Proc will return data for mapJobZip

Inputs : EmployersID
		 JobID

Returns : None

Authors : Sean Macklin 19-Apr-2016

History:

Notes:

Sample:

*******************************************************************/
	Begin Try
		Declare @intError int
		Declare @varMessage varchar(255)
		Declare @varSPName varchar(50)

		Select
			mapJobFileCompressionID,
			mapJobsID,
			Password,
			Description,
			ConsolidatedFileName,
			Active
		From mapJobZip
		Where mapJobsID = @intJobsID
	End Try
	
	Begin Catch

		--Get the SP Name from the SysObjects Table
		Select @varSPName = Name
		From SysObjects
		Where ID = @@PROCID

		-- Store the Error Message in the var
		Select @varMessage =	Case @intError
									When 1 Then 'Error There was a Problem Truncating the BAFF Tables'
									When 2 Then 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
								End

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
		RaisError (@varMessage, 16, 1)
	End Catch
	
	Return
End
Go

Exec dba.StageToDbo
Go