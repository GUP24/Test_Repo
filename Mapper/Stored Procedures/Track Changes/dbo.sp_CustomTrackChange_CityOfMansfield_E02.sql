Create Procedure stage.sp_CustomTrackChange_CityOfMansfield_E02
	(
		@intClientID		as int,
		@intJobID			as int,
		@intJobRunLogID		as int,
		@intTestMode		as int,
		@intAuditMode		as int,
		@intTrackChanges	as int
	)

As Begin

/******************************************************************
Purpose : This Proc will run job-specific Track Change Logic for BSwift City of Mansfield E02 (Job 3002)

Returns :   None

Authors :	Sean Macklin	30-May-2013

History	:

Notes	:
*******************************************************************/                              

	Declare	@varStoredProc	varchar(200),
			@varLogMsg		varchar(500),
			@vcRegValue		varchar(255),
			@varSPName		varchar(200),
			@varMessage		varchar(200),
			@iRowCount		Int
	/*
		DECLARE @intClientID  int
		DECLARE @intJobID   int
		DECLARE @intJobRunLogID  int
		DECLARE @intTestMode  int
		DECLARE @intAuditMode  int
		DECLARE @intTrackChanges int

		SET  @intClientID  = 7004
		SET  @intJobID    = 1546
		SET  @intJobRunLogID  = -1
		SET  @intTestMode   = 0
		SET  @intAuditMode  = 0
		SET  @intTrackChanges = 0
	*/                              
	                              
	Begin Try
		Set @varStoredProc = 'sp_CustomTrackChange_CityOfMansfield_E02'

		If (@intTrackChanges=1)                          
		Begin

			--Update Add type for records that have a null Rehire date but are not new records
			Set @varLogMsg = 'Update Add Type'

			Update DataIOeEnroll
			Set
				AddType = Case
							When (ME.ReHireDate Is  Null or ME.ReHireDate = '1900-01-01') Then Null 
							Else 'O'
						  End,
				EffectiveDate = Convert (Varchar, Case When (ME.ReHireDate Is Null or ME.ReHireDate = '1900-01-01') Then GetDate()  Else ME.RehireDate  End, 101)
			From DataIOeEnroll E
			Inner Join DataIOMember ME
				On ME.mapJobId = E.mapJobId
				And ME.MemberId = E.MemberId
			Where
					E.mapActionCode = 'N'
				And E.mapJobID = @intJobID

			Set @iRowCount = @@ROWCOUNT
			Set @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'

			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		End

	End Try

	Begin Catch
		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

		RAISERROR(@varMessage, 16, 1)                            
	End Catch

End

go
dba.stagetodbo
go
