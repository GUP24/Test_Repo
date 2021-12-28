 Create Procedure stage.sp_TCS_JobLogic_Costco_DL_Listing_Preprocess
						(
							@intClientID		as int,
							@intJobID			as int
						)


As
Begin

	/******************************************************************
	Purpose	:	This Proc will run job-specific logic for Costco DL Listing Preprocess

	Inputs	:	JobID
			
	Returns	:	None

	Authors	:	Sean Macklin	15-March-2019

	History	:	

	Notes	:		

	*******************************************************************/

	Declare @intJobRunLogID			int
	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)
	Declare @vcRegValue				varChar (255)
	Declare @intLoadJobId			Int

	Declare @varLogMsg				varchar(500)

	/*
		Declare	@intJobID			int
		Declare @intClientID		int

		Set		@intClientID		= 20035
		Set		@intJobID 			= 7382
	*/

	Begin Try

		Set @varSPName	= OBJECT_NAME(@@PROCID)

		/******************************************************************
		Get RestoreArchiveFromLoadLogID
		*******************************************************************/
		Set @varLogMsg = 'Get CurrentJobRunLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT

		If (@vcRegValue Is Null)
		Begin
			Set @intJobRunLogID = -1
		End
		Else
		Begin
			Set @intJobRunLogID  = Convert (Int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@intJobRunLogID)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Get LoadJobID
		*******************************************************************/
		Set @varLogMsg = 'Get LoadJobID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'LoadJobID',
								@vcRegValue OUTPUT

		If (@vcRegValue Is Null)
		Begin
			Set @intLoadJobId = 7382
		End
		Else
		Begin
			Set @intLoadJobId = Convert (Int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@intJobRunLogID)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Header Rows
		*******************************************************************/
		Set @varLogMsg = 'Write Header Rows'

		Insert Into DataIOGeneric (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2)
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,
			'H',
			NUll,
			NUll,
			'H',
			'H',
			'H',
			'H',
			Replace (Convert (VarChar,GetDate(),101),'/','')

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@intJobRunLogID)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail Rows
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Rows'

		Insert Into DataIOGeneric (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2,
			Field3,
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10)
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,
			'D',
			NUll,
			NUll,
			EEID,
			JobCode,
			Location,
			EEID,
			UserFirstName,
			UserLastName,
			UserCostcoRegion,
			CurrentUserEmail,
			NewUserEmail,
			JobDescription,
			JobCode,
			Location,
			ActionNeeded
		From carCostcoDLListing
		Where	mapJobId = @intLoadJobId
			And	ProcessDate Is Null
		Group By
			mapJobId,
			EEID,
			UserFirstName,
			UserLastName,
			UserCostcoRegion,
			CurrentUserEmail,
			NewUserEmail,
			JobDescription,
			JobCode,
			Location,
			ActionNeeded
		Order By Min (mapRecordId)

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@intJobRunLogID)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Remove Duplicate Rows
		*******************************************************************/
		Set @varLogMsg = 'Remove Duplicate Rows'

		Select 
			D.Field1,
			D.Field8,
			D.Field9,
			Right (Min (Case D.Field10
				When 'T' Then '1T'
				When 'C' Then '2C'
				When 'R' Then '3R'
				Else '4'+D.Field10
			End),1) As Field10
		Into #TmpDel
		From DataIOGeneric D
		Inner Join 
		(Select
			Field1,
			Field8,
			Field9
		From DataIOGeneric
		where	mapjobid = @intJobId
			And	mapDirectionFlag = 1
		Group By	Field1,
					Field8,
					Field9
		Having Count (*) > 1) T
			On	T.Field1 = D.Field1 
			And	T.Field8 = D.Field8
			And	T.Field9 = D.Field9 
		where	D.mapjobid = @intJobId
			And	D.mapDirectionFlag = 1
		Group By
			D.Field1,
			D.Field8,
			D.Field9

		Delete D
		From DataIOGeneric D
		Inner Join #TmpDel T
			On	T.Field1 = D.Field1 
			And	T.Field8 = D.Field8
			And	T.Field9 = D.Field9 
			And T.Field10 <> D.Field10
		Where	D.mapjobid = @intJobId
			And	D.mapDirectionFlag = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Trailer Rows
		*******************************************************************/
		Set @varLogMsg = 'Write Trailer Rows'

		Insert Into DataIOGeneric (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2)
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,
			'T',
			NUll,
			NUll,
			'T',
			'T',
			'T',
			'T',
			Count (*)
		From DataIOGeneric
		Where mapjobid = @intJobID
			And mapDirectionFlag = 1
			And mapRecordType = 'D'
			And IsNumeric (Field1) = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@intJobRunLogID)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Add quotes to fields - Header
		*******************************************************************/
		Set @varLogMsg = 'Add quotes to fields - Header'

		Update D
			Set Field1 = '"' + IsNull (Field1,'') + '"'
		From DataIOGeneric D
		Where	D.mapJobId = @intJobId 
			And D.mapDirectionFlag = 1
			And Field1 = 'H'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Add quotes to fields - Detail
		*******************************************************************/
		Set @varLogMsg = 'Add quotes to fields - Detail'

		Update D
			Set Field1 = '"' + IsNull (Field1,'') + '"',
				Field2 = '"' + IsNull (Field2,'') + '"',
				Field3 = '"' + IsNull (Field3,'') + '"',
				Field4 = '"' + IsNull (Field4,'') + '"',
				Field5 = '"' + IsNull (Field5,'') + '"',
				Field6 = '"' + IsNull (Field6,'') + '"',
				Field7 = '"' + IsNull (Field7,'') + '"',
				Field8 = '"' + IsNull (Field8,'') + '"',
				Field9 = '"' + IsNull (Field9,'') + '"',
				Field10 = '"' + IsNull (Field10,'') + '"'
		From DataIOGeneric D
		Where	D.mapJobId = @intJobId 
			And D.mapDirectionFlag = 1
			And IsNumeric (Field1) = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Add quotes to fields - Trailer
		*******************************************************************/
		Set @varLogMsg = 'Add quotes to fields - Trailer'

		Update D
			Set Field1 = '"' + IsNull (Field1,'') + '"'
		From DataIOGeneric D
		Where	D.mapJobId = @intJobId 
			And D.mapDirectionFlag = 1
			And Field1 = 'T'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch

End
Go

Exec dba.stagetodbo
Go