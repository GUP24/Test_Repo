 Create Procedure stage.sp_TCS_Validate_SSIS_Load (@intJobID as int)
 
As
Begin

Declare @intJobsID int = 6452


	If Exists (Select * From mapJobSSISPackageConfig Where mapJobId = @intJobId And SSISPackageName Like 'mapBasDataLoader%')
	Begin
		If Not Exists (Select * From BASCLaim Where mapjobid = @intJobID)
				Begin
					RaisError ('No BAS data exists for this Job.', 16, 1)

				End
	End

	If Exists (Select * From mapJobSSISPackageConfig Where mapJobId = @intJobId And SSISPackageName Like 'mapNaviLinkDataLoader%')
	Begin
		If Not Exists (Select * From FMLEvent Where mapjobid = @intJobID And Cast (mapJobRunDate As Date) = Cast (GetDAte() As Date))
				Begin
					RaisError ('No FML data exists for this Job.', 16, 1)
				End
	End

End
Go

Exec dba.StageToDbo
Go