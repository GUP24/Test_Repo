Create Procedure stage.sp_get_MessageQueue_Details
	(
		@intJobID  as int
	)

As Begin
	Select 
		MQ.ProcessOrder,
		MQ.MessageQueue,
		MQ.SQLStatement,
		MQ.mapFileFormatsID
	From mapJobsMessageQueue MQ
	Where 
			MQ.mapJobsID = @intJobID
	Order By ProcessOrder
End

go
dba.stagetodbo
go
