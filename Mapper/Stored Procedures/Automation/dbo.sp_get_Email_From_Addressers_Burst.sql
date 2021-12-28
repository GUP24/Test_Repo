Create Procedure stage.sp_get_Email_From_Addressers_Burst
								(
								@intJobsID			as int,
								@intEmailTypesID	as int)


As
Begin

	/******************************************************************
	Purpose : This Proc will

	Inputs : EmployersID
	JobID

	Returns : None

	Authors : 

	Notes:

	Sample:

	DECLARE @varValue varchar(255)

	exec sp_get_Email_From_Addressers 49, 12
	*******************************************************************/

	DECLARE @intFromID int


	Select @intFromID = emailFromID from mapJobsEmailBodySubjectToMappings
	Where mapJobsID = @intJobsID and eeEmailTypesID = @intEmailTypesID

	if(@intFromID is null)
	select @intFromID = emailFromID from mapJobsEmailBodySubjectToMappings
	where mapJobsID = -1 and eeEmailTypesID = @intEmailTypesID

	select EmailAddress from mapJobsEmailFrom
	where emailFromID = @intFromID


	Return

End
Go

Exec dba.StageToDBO
Go