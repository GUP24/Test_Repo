Create Procedure stage.sp_TCS_NexTier_XML_Format (@intClientID Int, @intJobID Int)

As
Begin

	/******************************************************************
	Purpose	:	This Proc will Format the XML File For NexTier

	Inputs	:	JobID
			
	Returns	:	None

	Authors	:	Sean Macklin	17-Aug-2021

	History	:	

	Notes	:		
				mapFileFormatsId	mapTablesID	TableName		File
				4201				1531		DataIOGeneric_1	NexTierDisability_.xml
				4202				1595		DataIOGeneric_3	NexTierLeave_.xml
				4203				1598		DataIOGeneric_5	NexTierPay_.xml
NexTierDisability_.xml	False	4201
NexTierLeave_.xml	False	4202
NexTierPay_.xml	False	4203


	*******************************************************************/
	Declare	@varSPName				varchar(50)
	Declare @varLogMsg				varchar(500)

	Declare
			@intSystemID		as int = 1,
			@intJobRunLogID		as int

	Begin Try

		Set @varSPName	= OBJECT_NAME(@@PROCID)

		Select
			@intJobRunLogID = Value
		From mapJobsRegistry
		Where mapJobsId = @intJobId
			And KeyValue = 'CurrentJobRunLogID'

		------------------------------------------------------------------------------------------------------------------------------------------------------------------
		Set @varLogMsg = 'Disability Records'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Set KeyField1 To mapRecordId for Sorting
		*******************************************************************/
		Set @varLogMsg = 'Set KeyField1 To mapRecordId for Sorting'

		Update D
			Set KeyField1 = mapRecordId,
				Field1 = Replace (Field1, '???','')
		From DataIOGeneric_1 D

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
	
		/******************************************************************
		Insert File Heading
		*******************************************************************/
		Set @varLogMsg = 'Insert File Heading'

		Insert Into DataIOGeneric_1 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,	
			KeyField1,
			Field1)
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,	
			0,
			'<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Fix EmployeeImport Node
		*******************************************************************/
		Set @varLogMsg = 'Fix EmployeeImport Node'

		Update D
			Set Field1 = '<EmployeeImport xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance>"'
		From DataIOGeneric_1 D
		Where Field1 = '<EmployeeImport>'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Add rows for blank file
		*******************************************************************/
		Set @varLogMsg = 'Add rows for blank file'

		Insert Into DataIOGeneric_1 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,	
			KeyField1,
			Field1)
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,	
			1,
			'<EmployeeImport xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance>"'
		Where Not Exists (Select * From DataIOGeneric_1 D Where D.mapJobId = @intJobID And Field1 = '</EmployeeImport>')
		Union
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,	
			2,
			'</EmployeeImport>'
		Where Not Exists (Select * From DataIOGeneric_1 D Where D.mapJobId = @intJobID And Field1 = '</EmployeeImport>')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Format row spacing
		*******************************************************************/
		Set @varLogMsg = 'Format row spacing'

		Update D
			Set Field1 = Case
							When Field1 Like '<Employee>%' Then Space (2)
							When Field1 Like '<XRefCode>%' Then Space (4)
							When Field1 Like '<EmployeeNumber>%' Then Space (4)
							When Field1 Like '<FirstName>%' Then Space (4)
							When Field1 Like '<LastName>%' Then Space (4)
							When Field1 Like '<EmployeeProperty>%' Then Space (4)
							When Field1 Like '<PropXRefCode>%' Then Space (6)
							When Field1 Like '<EffectiveStart>%' Then Space (6)
							When Field1 Like '<EffectiveEnd>%' Then Space (6)
							When Field1 Like '<Value>%' Then Space (6)
							When Field1 Like '</EmployeeProperty>%' Then Space (4)
							When Field1 Like '</Employee>%' Then Space (2)
							Else Space (0)
						End + Field1
		From DataIOGeneric_1 D
		Where D.mapJobId = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		------------------------------------------------------------------------------------------------------------------------------------------------------------------
		Set @varLogMsg = 'Leave Records'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Set KeyField1 To mapRecordId for Sorting
		*******************************************************************/
		Set @varLogMsg = 'Set KeyField1 To mapRecordId for Sorting'

		Update D
			Set KeyField1 = mapRecordId,
				Field1 = Replace (Field1, '???','')
		From DataIOGeneric_3 D

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
	
		/******************************************************************
		Insert File Heading
		*******************************************************************/
		Set @varLogMsg = 'Insert File Heading'

		Insert Into DataIOGeneric_3 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,	
			KeyField1,
			Field1)
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,	
			0,
			'<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Fix EmployeeImport Node
		*******************************************************************/
		Set @varLogMsg = 'Fix EmployeeImport Node'

		Update D
			Set Field1 = '<EmployeeImport xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance>"'
		From DataIOGeneric_3 D
		Where Field1 = '<EmployeeImport>'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Add rows for blank file
		*******************************************************************/
		Set @varLogMsg = 'Add rows for blank file'

		Insert Into DataIOGeneric_3 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,	
			KeyField1,
			Field1)
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,	
			1,
			'<EmployeeImport xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance>"'
		Where Not Exists (Select * From DataIOGeneric_3 D Where D.mapJobId = @intJobID And Field1 = '</EmployeeImport>')
		Union
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,	
			2,
			'</EmployeeImport>'
		Where Not Exists (Select * From DataIOGeneric_3 D Where D.mapJobId = @intJobID And Field1 = '</EmployeeImport>')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Format row spacing
		*******************************************************************/
		Set @varLogMsg = 'Format row spacing'

		Update D
			Set Field1 = Case
							When Field1 Like '<Employee>%' Then Space (2)
							When Field1 Like '<XRefCode>%' Then Space (4)
							When Field1 Like '<EmployeeNumber>%' Then Space (4)
							When Field1 Like '<FirstName>%' Then Space (4)
							When Field1 Like '<LastName>%' Then Space (4)
							When Field1 Like '<EmployeeProperty>%' Then Space (4)
							When Field1 Like '<PropXRefCode>%' Then Space (6)
							When Field1 Like '<EffectiveStart>%' Then Space (6)
							When Field1 Like '<EffectiveEnd>%' Then Space (6)
							When Field1 Like '<Value>%' Then Space (6)
							When Field1 Like '</EmployeeProperty>%' Then Space (4)
							When Field1 Like '</Employee>%' Then Space (2)
							Else Space (0)
						End + Field1
		From DataIOGeneric_3 D
		Where D.mapJobId = @intJobID

		------------------------------------------------------------------------------------------------------------------------------------------------------------------
		Set @varLogMsg = 'Pay Records'
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Set KeyField1 To mapRecordId for Sorting
		*******************************************************************/
		Set @varLogMsg = 'Set KeyField1 To mapRecordId for Sorting'

		Update D
			Set KeyField1 = mapRecordId,
				Field1 = Replace (Field1, '???','')
		From DataIOGeneric_5 D

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
	
		/******************************************************************
		Insert File Heading
		*******************************************************************/
		Set @varLogMsg = 'Insert File Heading'

		Insert Into DataIOGeneric_5 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,	
			KeyField1,
			Field1)
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,	
			0,
			'<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Fix EmployeeImport Node
		*******************************************************************/
		Set @varLogMsg = 'Fix EmployeeImport Node'

		Update D
			Set Field1 = '<EmployeeImport xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance>"'
		From DataIOGeneric_5 D
		Where Field1 = '<EmployeeImport>'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Add rows for blank file
		*******************************************************************/
		Set @varLogMsg = 'Add rows for blank file'

		Insert Into DataIOGeneric_5 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,	
			KeyField1,
			Field1)
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,	
			1,
			'<EmployeeImport xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance>"'
		Where Not Exists (Select * From DataIOGeneric_5 D Where D.mapJobId = @intJobID And Field1 = '</EmployeeImport>')
		Union
		Select
			@intJobID,
			@intJobRunLogID,
			1,
			1,
			@intClientID,	
			2,
			'</EmployeeImport>'
		Where Not Exists (Select * From DataIOGeneric_5 D Where D.mapJobId = @intJobID And Field1 = '</EmployeeImport>')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

		/******************************************************************
		Format row spacing
		*******************************************************************/
		Set @varLogMsg = 'Format row spacing'

		Update D
			Set Field1 = Case
							When Field1 Like '<Employee>%' Then Space (2)
							When Field1 Like '<XRefCode>%' Then Space (4)
							When Field1 Like '<EmployeeNumber>%' Then Space (4)
							When Field1 Like '<FirstName>%' Then Space (4)
							When Field1 Like '<LastName>%' Then Space (4)
							When Field1 Like '<EmployeeProperty>%' Then Space (4)
							When Field1 Like '<PropXRefCode>%' Then Space (6)
							When Field1 Like '<EffectiveStart>%' Then Space (6)
							When Field1 Like '<EffectiveEnd>%' Then Space (6)
							When Field1 Like '<Value>%' Then Space (6)
							When Field1 Like '</EmployeeProperty>%' Then Space (4)
							When Field1 Like '</Employee>%' Then Space (2)
							Else Space (0)
						End + Field1
		From DataIOGeneric_5 D
		Where D.mapJobId = @intJobID
	
	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varLogMsg = @varSPName + ' :: ' + ISNULL(@varLogMsg,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0,0 
		 
		 RaisError(@varLogMsg, 16, 1) 
	End Catch

End
Go

Exec dba.StageTodbo
Go