Create Procedure stage.sp_JobLogic_Job_SyncTableRecordCount (
	@intmapJobId int,
	@TableName VarChar (255))

As Begin

/*************************************************************************
Purpose : Counts records in Mapper sync tables and stores results
Inputs :
Returns :
Created : Sean Macklin 18-Apr-2016
History :

*************************************************************************/

	Begin Try

		Declare @varSPName VarChar(50)
		Declare @varMessage VarChar(50)
		Declare @varSql VarChar(8000)

		Select @varSql = 'Insert Into mapJobsSyncTableRecordCount Select ' 
				+ COLUMN_NAME
				+ ' as JobID, '''
				+ TABLE_NAME
				+ ''' as TableName, Count(*) as cnt From '
				+ TABLE_NAME 
				+ ' With (NoLock) Where ' 
				+ Column_Name + ' = ' + Cast (@intmapJobId As Varchar) + ' Group By ' + COLUMN_NAME
		From INFORMATION_SCHEMA.COLUMNS
		Where TABLE_NAME In (Select TableName From mapSync Where TableName = @TableName)
								And	TABLE_SCHEMA = 'DBO'
								And COLUMN_NAME IN ('mapJobsID', 'mapJobID')


		Delete From mapJobsSyncTableRecordCount
		Where	mapJobsID = @intmapJobId
			And TableName = @TableName

		Exec (@varSql)

	End Try
	Begin Catch

		--Get the SP Name from the SysObjects Table
		Select @varSPName = Name FROM SysObjects WHERE ID = @@PROCID

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		RaisError(@varMessage, 16, 1)

	End Catch;

End
Go

Exec DBA.StageToDBO
Go
