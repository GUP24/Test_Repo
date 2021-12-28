Create Procedure [stage].[sp_VBBilling_AFGE_Logic]
	(    
	@intClientID  int,
	@intJobID    int,
	@intSystemID  int,
	@intDirectionFlag int
	)    
    
As Begin

	Declare @vcRegValue varchar(255)
	Declare @intJobRunLogID int
	Declare @UsechangeView int
	Declare @varLogMsg varchar(255)
	Declare @varMessage    varchar(2000)  
	Declare @varSPName    varchar(100)  

	Declare @TmpHeader Table (
			BillSeq Int Identity (1,1),
			GroupIdentifier VarChar(9))

	Set NoCount On
	Begin Try
  
		Select @varSPName = Name From SysObjects Where ID = @@PROCID  
		/*************************************************************************  
		 Get Job Parameters
		*************************************************************************/  
		Set @varLogMsg = 'Get Job Parameters'  

		Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'VBUseChangeView', @vcRegValue Output
		Set @UsechangeView = @vcRegValue

		Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue OUTPUT  
		Set @intJobRunLogID = @vcRegValue  

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

		/*************************************************************************  
		 Create Division Header Records
		*************************************************************************/  
		Set @varLogMsg = 'Create Division Header Records'  

		If (@UsechangeView = '1')
		Begin
			Insert Into @TmpHeader (GroupIdentifier)
			Select Distinct
				D.GroupIdentifier_SSNLevel
			From DataIOCaseCustomizationChange D
			Where D.mapJobID = @intJobID
				And D.mapErrorCode Is Null
			Order By
				D.GroupIdentifier_SSNLevel
		End
		Else
		Begin
			Insert Into @TmpHeader (GroupIdentifier)
			Select Distinct
				D.GroupIdentifier_SSNLevel
			From DataIOPolicyCurrent D
			Where D.mapJobID = @intJobID
				And D.mapErrorCode Is Null
			Order By
				D.GroupIdentifier_SSNLevel
		End

		Insert Into DataIOGenericVBBilling (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2,
			Field3,
			Field4,
			Field5,
			Field6,
			Field7)
		Select Distinct
			@intJobID, 
			@intJobRunLogID, 
			@intDirectionFlag,
			@intSystemID,
			@intClientID, 
			D.GroupIdentifier,
			D.GroupIdentifier,
			D.GroupIdentifier,
			'H', --REC-TYPE
			Right ('00000000' + cast (D.BillSeq As VarChar),8),--BILL-SEQ
			'',	--FILLER-1	
			D.GroupIdentifier,	--GROUP-NO
			'',	--FILLER-2
			Convert (VarChar(8),GetDate(),112),	--CREATE-DATE
			''--FILLER-3
		From @TmpHeader D
		Order By
			D.GroupIdentifier

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

		/*************************************************************************  
		 Format Out Records
		*************************************************************************/  
		Set @varLogMsg = 'Format Out Records'

		Update DataIOGenericVBBilling 
			Set Field9 = Case Field1
							When 'H' Then
								  Left (IsNull (Field1,'') + Space (1),1)
								+ Left (IsNull (Field2,'') + Space (8),8)
								+ Left (IsNull (Field3,'') + Space (10),10)
								+ Left (IsNull (Field4,'') + Space (9),9)
								+ Left (IsNull (Field5,'') + Space (11),11)
								+ Left (IsNull (Field6,'') + Space (8),8)
								+ IsNull (Field7,'')
							When 'D' Then
								  Left (IsNull (Field1,'') + Space (1),1)
								+ Left (IsNull (Field2,'') + Space (9),9)
								+ Left (IsNull (Field3,'') + Space (15),15)
								+ Left (IsNull (Field4,'') + Space (15),15)
								+ Left (IsNull (Field5,'') + Space (5),5)
								+ Left (IsNull (Field6,'') + Space (1),1)
								+ Left (IsNull (Field7,'') + Space (11),11)
								+ IsNull (Field8,'')
						End
		From DataIOGenericVBBilling
		Where mapJobId = @intJobID

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

	End Try
	Begin Catch
		--Get the SP Name from the SysObjects Table  
		SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID  
	  
		-- Store the Error Message in the var  
		SET @varMessage = 'Error Number is:' + Cast(ERROR_NUMBER() as varchar)  
		SET @varMessage = @varMessage + ';Error Message is: ' + ERROR_MESSAGE()  
		SET @varMessage = @varMessage + ';Error At Line:' + Cast(ERROR_LINE() as varchar)  
	  
		--This will Raise the Error with the SP Name :: Error Message Set Above  
		SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
	  
		/*************************************************************************  
		Log Error and Conclude Job Logging to mapDataProcessorMonitor  
		*************************************************************************/  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0  

		RAISERROR(@varMessage, 16, 1)  
	End Catch
  
End
Go

Exec dba.StageToDbo
Go