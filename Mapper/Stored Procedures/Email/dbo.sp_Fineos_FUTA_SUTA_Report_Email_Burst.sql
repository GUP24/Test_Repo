Create Procedure stage.sp_Fineos_FUTA_SUTA_Report_Email_Burst
	(
		@intJobID int
	)

As
Begin
/*************************************************************************
Purpose : Returns list of files and Email to addresses for Fineos FUTA SUTA report
Inputs :
Returns : None
Created : 06-Oct-2021
History :

*************************************************************************/
	Declare	@varSPName		varchar(50)
	Declare @varLogMsg		varchar(500)
	Declare @SafeMode		Int = 1

	Declare @ResSet Table (	EmailTo VarChar (1000),
							FileName Varchar(1000),
							FileCompression Int,
							EmailTypeID Int,
							EmailBcc VarChar (1000),
							EmailSubject VarChar (1000),
							EmailBody VarChar (max),
							Idx VarChar (100))


	Set @varSPName	= OBJECT_NAME(@@PROCID)

	Begin Try

		Select @SafeMode =	Case 
								When  JR.Value Is Not Null Then 1
								When DatabaseName <> 'MapperP' Then 1
								Else 0
							End
		From	mapJobsRegistry JR
		Left Join mapServerAddresses SA
			On mapServerAddressesID = 1
		Where	JR.mapJobsId = @intJobID
			And	JR.KeyValue = 'varEmail_Burst_SendTo_SAFEMODE'

--Select @SafeMode =	0

		/******************************************************************
		Write Detail
		*******************************************************************/
		Insert Into @ResSet (
			EmailTo,
			FileName,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody,
			Idx)
		Select Distinct
			D.Field13,
			MFC.FileDirectory + IsNull(MFC.FileNamePrefix,'') + IsNull(MFC.FileName,'') + '_' + RTrim (D.Field14) + IsNull(MFC.FileNameSuffix,'') as FileName,
			IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
			13 As EmailTypeID,
			JRBCC.Value,
			'ENCRYPTME Unum Life Insurance of America: Quarterly FUTA/SUTA Benefits Report' As EmailSubject,
			EB.Content As EmailBody,
			D.Field14
		From mapFileCreator MFC
		Inner Join mapFieldFormats MFF
			on MFC.mapFileFormatsID = MFF.mapFileFormatsID
		Inner Join DataIOGeneric D
			On	mapJobID = MFC.mapJobsId
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
		Left Join mapJobFileCompressionFileCreator FCFC  
			On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
		Inner Join mapJobsRegistry JR
			On	JR.mapJobsId = MFC.mapJobsId
			And	JR.KeyValue = 'varEmail_Burst_SendTo_NoContact'
		Inner Join mapJobsRegistry JRBCC
			On	JRBCC.mapJobsId = MFC.mapJobsId
			And	JRBCC.KeyValue = 'varEmail_Burst_SendTo_BusinessDL'
		Inner Join mapJobsEmailBodySubjectToMappings EM
			On	EM.mapJobsId= MFC.mapJobsID
		Inner Join mapJobsEmailBody EB
			On	EB.emailBodyId = EM.emailBodyId
		Inner Join mapJobsEmailSubject ES
			On	ES.emailSubjectId = EM.emailSubjectId
		Left Join mapServerAddresses SA
			On	SA.mapServerAddressesID = 10
			And SA.DataBaseName <> 'PRODUCTION'
		Where	MFC.mapJobsID = @intJobID
			And	MFC.mapFileCreatorStandardID IS NULL
			And	MFC.mapFileFormatsID IS NOT NULL
			And	IsNull(MFC.[ActiveFileCreatorStep],0) = 1
			And MFC.BurstSP Is Not Null

		/******************************************************************
		Write Detail Missing Division Name
		*******************************************************************/
		Insert Into @ResSet (
			EmailTo,
			FileName,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody,
			Idx)
		Select Distinct
			JR.Value,
			MFC.FileDirectory +  ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + RTrim (D.Field14) + 'Policy Holder Name Not Found'  + ISNULL(MFC.FileNameSuffix,'') as FileName,
			IsNull (FCFC.mapJobFileCompressionID,0) As FileCompression,
			13 As EmailTypeID,
			JRBCC.Value,
			'ERROR: Policy Holder Name Not Found' As EmailSubject,
			EB.Content As EmailBody,
			D.Field14
		From mapFileCreator MFC
		Inner Join mapFieldFormats MFF
			on MFC.mapFileFormatsID = MFF.mapFileFormatsID
		Inner Join DataIOGeneric D
			On	mapJobID = MFC.mapJobsId
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
		Left Join mapJobFileCompressionFileCreator FCFC  
			On FCFC.mapFileCreatorID = mfc.mapFileCreatorID  
		Inner Join mapJobsRegistry JR
			On	JR.mapJobsId = MFC.mapJobsId
			And	JR.KeyValue = 'varEmail_Burst_SendTo_NoContact'
		Inner Join mapJobsRegistry JRBCC
			On	JRBCC.mapJobsId = MFC.mapJobsId
			And	JRBCC.KeyValue = 'varEmail_Burst_SendTo_BusinessDL'
		Inner Join mapJobsEmailBodySubjectToMappings EM
			On	EM.mapJobsId= MFC.mapJobsID
		Inner Join mapJobsEmailBody EB
			On	EB.emailBodyId = EM.emailBodyId
		Inner Join mapJobsEmailSubject ES
			On	ES.emailSubjectId = EM.emailSubjectId
		Left Join mapServerAddresses SA
			On	SA.mapServerAddressesID = 10
			And SA.DataBaseName <> 'PRODUCTION'
		Where	MFC.mapJobsID = @intJobID
			And	MFC.mapFileCreatorStandardID IS NULL
			And	MFC.mapFileFormatsID IS NOT NULL
			And	IsNull(MFC.[ActiveFileCreatorStep],0) = 1
			And IsNull (Field3,'') = ''
			And IsNull (Field14,'') Not Like '%Email Address Not Found%'
			And MFC.BurstSP Is Not Null

		/******************************************************************
		Update Email Address If SafeMode
		*******************************************************************/
		If @SafeMode = 1

		Begin
			Update Res
				Set EmailSubject = Replace(EmailSubject,'ENCRYPTME ','') + ' -- ' + EmailTo,
					EmailTo = JR.Value
			From @ResSet Res
				Inner Join mapJobsRegistry JR
				On	JR.mapJobsId = @intJobID
				And	JR.KeyValue = 'varEmail_Burst_SendTo_SAFEMODE'

			Select  @varLogMsg = 'SAFEMODE - Emails sent to ' + JR.Value
			From mapJobsRegistry JR
			Where JR.mapJobsId = @intJobID
				And	JR.KeyValue = 'varEmail_Burst_SendTo_SAFEMODE'

			Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, @varSPName, @varLogMsg

		End

		/******************************************************************
		Update Email Body - {QUARTER}
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{QUARTER}',IsNull (D.Field4,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field14 = Res.Idx

		/******************************************************************
		Update Email Body - {POLICY}
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{POLICY}',IsNull (D.Field1,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field14 = Res.Idx

		/******************************************************************
		Update Email Body - {DIVISION}
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{DIVISION}',IsNull (D.Field2,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field14 = Res.Idx

		/******************************************************************
		Update Email Body - 
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{DIVISIONNAME}',IsNull (', for ' + D.Field3,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field14 = Res.Idx


		/******************************************************************
		Update Email Body - {RUNDATE}
		*******************************************************************/
			Update Res
				Set EmailBody = Replace (EmailBody,'{RUNDATE}',IsNull (D.Field10,''))
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field14 = Res.Idx

		/******************************************************************
		Update Email Subject Errors
		*******************************************************************/
			Update Res
				Set EmailSubject = Case
--										When D.Field3 Is Null Then 'ERROR: Policy Holder Name Not Found'
										When D.Field13 = JR.Value Then 'ERROR: FUTA SUTA Email Address Not Found'
										Else EmailSubject
									End --+ IsNull (' - ' + dbo.mapProperCase (Left (SA.DataBaseName,3)),'')
			From @ResSet Res
			Inner Join DataIOGeneric D
				On	mapJobID =  @intJobID
				And mapRecordType = 'DT'
				And mapDirectionFlag = 0
				And mapErrorCode Is Null
				And D.Field14 = Res.Idx
			Inner Join mapJobsRegistry JR
				On	JR.mapJobsId = D.mapJobId
				And	JR.KeyValue = 'varEmail_Burst_SendTo_NoContact'
			Left Join mapServerAddresses SA
				On	SA.mapServerAddressesID = 10
				And SA.DataBaseName <> 'PRODUCTION'

		/******************************************************************
		Get Data
		*******************************************************************/
		Select
			Res.EmailTo,
			FileName,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody
		From @ResSet Res
		Order By Res.FileName

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varLogMsg = @varSPName + ' :: ' + IsNull(@varLogMsg,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, -1, 0, 'Error', @varLogMsg, 0,0 
		 
		 RaisError(@varLogMsg, 16, 1) 
	End Catch

End
Go

Exec dba.StageToDBO
Go