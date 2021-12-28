Create Procedure [Stage].[sp_EOI_PEL_Get_Emails_ToBurst] ( @intJobID int )
As
/******************************************************************    
Purpose : This Proc will build a list of emails that are to be sent by the EOI Process
		  the List will be stored in the tabls ETS_EOI_EmailsToSend.
Returns : None    
Authors : Seamus Cunningham 2019-05-01    
History : 
Notes:   Enviorment and SafeMode Settings will be used to stop emails sending externaly from non PROD Enviorments 
    
*******************************************************************/    
BEGIN TRY

	DECLARE @varMessage  varchar(255)    
	DECLARE @varSPName  varchar(50)    
	Declare @vcRegValue    varchar(255)   

	Declare @intClientID as int = (Select mapEmployersID From MapJobs where MapJobsID = @intJobID)
	Declare @intPEL_MaxListSize as int = (Select Cast(Value as int) From mapJobsRegistry where MapJobsID = @intJobID and KeyValue = 'PEL_MaxListSize')
	Declare @intJobRunLogID as int = (Select Cast(Value as int) From mapJobsRegistry where MapJobsID = @intJobID and KeyValue = 'CurrentJobRunLogID')

	SET @varSPName  = OBJECT_NAME(@@PROCID)  

	Declare @SAFEMODE as bit = 1
	Declare @ProdEnviorment as bit = 0
	Declare @SAFEMODE_SendTo as varchar(8000) = (Select value from mapJobsRegistry where Keyvalue = 'varEmail_Burst_SendTo_SAFEMODE' and mapJobsID = @intJobID)
	Declare @BusinessDL_SendTo as varchar(8000) = (Select value from mapJobsRegistry where Keyvalue = 'varEmail_Burst_SendTo_BusinessDL' and mapJobsID = @intJobID)
	Declare @BCC_BusinessDL_SendTo as varchar(8000) 

	if (Select DatabaseName from mapServerAddresses where mapServerAddressesID = 1) = 'MapperP'
		Set @ProdEnviorment = 1
	Else 
		Set @ProdEnviorment = 0
 
	if @ProdEnviorment = 1 and  isnull(@SAFEMODE_SendTo,'') = ''
		Set @SAFEMODE = 0
	Else 
		Set @SAFEMODE = 1
	
	/******************************************************************  
	Check Enviorment and SafeMode Settings
	Note: Jobs Registry Key (varEmail_Burst_SendTo_BusinessDL) is used as the SendTo When the PA email is invalid 
	*******************************************************************/  
	if [DBO].[mapIsValidEmails](@BusinessDL_SendTo) = 0 
	Begin

		SELECT	@varSPName  = OBJECT_NAME(@@PROCID)   
		SELECT	@varMessage = 'Error BusinessDL invalid email format: ' + Cast(isnull(@BusinessDL_SendTo,'') as varchar)   
		SET		@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    

		RAISERROR(@varMessage, 16, 1) 
	End

	/******************************************************************  
	Check Enviorment and SafeMode Settings
	Note: SAFEMODE should only be used in Sub Production Enviorments
	*******************************************************************/  
--	if @ProdEnviorment = 1 and isnull(@SAFEMODE_SendTo,'') <> ''
--	Begin

--		SELECT	@varSPName  = OBJECT_NAME(@@PROCID)   

--SELECT	@varMessage = 
--'Error SendTo_SAFEMODE set in Production not valid:
--' + Cast(isnull(@SAFEMODE_SendTo,'') as varchar)   

--		SET		@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    

--		RAISERROR(@varMessage, 16, 1) 
--	End

	/******************************************************************  
	Check Enviorment and SafeMode Settings
	Note: Jobs Registry Key (varEmail_Burst_SendTo_SAFEMODE) is used as the SendTo,
	When running in Sub Production Enviorments, So that testing can be done.  
	*******************************************************************/  
	if @SAFEMODE = 1 and [DBO].[mapIsValidEmails](@SAFEMODE_SendTo) = 0 
	Begin

		SELECT	@varSPName  = OBJECT_NAME(@@PROCID)   

SELECT	@varMessage = 'Error SendTo_SAFEMODE invalid email format:
' + Cast(isnull(@SAFEMODE_SendTo,'') as varchar)   
		
		SET		@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    

		RAISERROR(@varMessage, 16, 1) 
	End

	Set @varMessage = 

'Safe Mode Settings:(ProdEnv,SafeMode,@SAFEMODE_SendTo)
' + Cast(@ProdEnviorment as varchar)  + ',' + Cast(@SAFEMODE as varchar) + ',' + isnull(@SAFEMODE_SendTo,'')        

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varMessage   


	/******************************************************************                        
	Set Run Date                        
	*******************************************************************/                         
	Declare @RunDate as Date
	Set @varMessage = 'Set Run Date'                         

	Exec sp_mapGetDBRegValue @intClientID,           
		  @intJobID,                         
		  'JobRunDate',                        
		  @vcRegValue OUTPUT                        
                               
	If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)                        
	Begin                        
	 Set @runDate = Convert (VarChar(10),GetDate(),126)                        
	End                        
	Else                        
	Begin                        
	 Set @runDate = Convert (VarChar(10),Cast (@vcRegValue As Date),126)           
	End                        
                        
	Set @vcRegValue = NULL                        
                         
	Set @varMessage = @varMessage + ' - ' + Cast (@RunDate as varchar)                        
                        
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varMessage   

    /************************
    Clear Send Table 
    ************************/
    Delete From ETS_EOI_EmailsToSend where mapJobID = @intJobID
	
   /************************
    Get New Data 
    ************************/
	Select 
	row_number() OVER (ORDER BY PolicyNumber,TName,ContactEmail,ETSIdentifier) as RowNum,
	T.* 
	into #TmpSendList 
	From 
	(
	Select  
		mapJobID, 
		Field3 as PolicyNumber, 
		Rtrim(Field6) as EmployerName,  
		Field14 as ETSIdentifier,
		'EE_EOI_Initial'  as TName,

		Rtrim(Field12) as ContactEmail
		,Count(Field3) as NumStakeholders  
		,Null as DIV
	From DataIOGeneric_1
	Where
	mapJobID =   @intJobID
	and mapRecordType in ('EE') 
	and mapErrorCode is null 
	and mapActioncode in ('N','C')
	and field16 >= 0  
	and Cast(Field60 as Date) = Cast(@Rundate as Date)
	and	Field61 is null
	and Field62 is null
	Group by mapJobID,Field3, Field6, Field12,Field14

	union 

	Select  
		mapJobID, 
		Field3 as PolicyNumber, 
		Rtrim(Field6) as EmployerName,  
		Field14 as ETSIdentifier,
		'EE_EOI_Reminder'  as TName,

		Rtrim(Field12) as ContactEmail
		,Count(Field3) as NumStakeholders  
		,Null as DIV

	From DataIOGeneric_1
	Where
	mapJobID =   @intJobID
	and mapRecordType in ('EE') 
	and mapErrorCode is null 
	and mapActioncode in ('N','C')
	and Field16 >= 20  
	and Field60 is not null
	and	Cast(Field61 as Date) = Cast(@Rundate as Date)
	and Field62 is null
	Group by mapJobID,Field3,Field6, Field12,Field14

	union 

	Select  
		mapJobID, 
		Field3 as PolicyNumber, 
		Rtrim(Field6) as EmployerName,  
		Field14 as ETSIdentifier,
		'EE_EOI_Final_Notice'  as TName,

		Rtrim(Field12) as ContactEmail
		,Count(Field3) as NumStakeholders  
		,Null as DIV

	From DataIOGeneric_1
	Where
	mapJobID =   @intJobID
	and mapRecordType in ('EE') 
	and mapErrorCode is null 
	and mapActioncode in ('N','C')
	and Field16 >= 30  
	and Field60 is not null
	and Field61 is not null
	and	Cast(Field62 as Date) = Cast(@Rundate as Date)
	Group by mapJobID,Field3,Field6, Field12,Field14

	union 

	Select Distinct 
		mapJobID, 
		Field3 as PolicyNumber, 
		Rtrim(Field6) as EmployerName,  
		null as ETSIdentifier,
		Case 
		When Count(Field3) >= @intPEL_MaxListSize then 'PA_EOI_FYI_Attached'
		Else 'PA_EOI_FYI_List' end as TName,

		Rtrim(Field11) as ContactEmail           
	
		,Count(Field3) as NumStakeholders  
		,Max(Field4) as DIV

	From DataIOGeneric_1
	Where  
	mapJobID = @intJobID
	and mapRecordType in ('EE') 
	and mapErrorCode is null 
	and mapActioncode in ('N','C')
	and isnull(Field60,'') <> ''
	and Field61 is null
	and Field62 is null
	Group by mapJobID,Field3,Field6, Field11

	union 

	Select Distinct 
		mapJobID, 
		Field3 as PolicyNumber, 
		Rtrim(Field6) as EmployerName,  
		null as ETSIdentifier,
		Case 
		When Count(Field3) >= @intPEL_MaxListSize then 'PA_EOI_Action_Required_Attached'
		Else 'PA_EOI_Action_Required_List' end as TName,

		Rtrim(Field11) as ContactEmail        
		,Count(Field3) as NumStakeholders 
		,Max(Field4) as DIV

	From DataIOGeneric_1
	Where 
	mapJobID = @intJobID
	and mapRecordType in ('PA') 
	and mapErrorCode is null 
	and mapActioncode in ('N','C')
	and isnull(Field60,'') <> ''
	Group by mapJobID,Field3,Field6, Field11

	) T


	Declare @MaxRowNUMBER as int = (Select Max(RowNum) from #TmpSendList)
	Declare @CurRowNUMBER as int = 1

	/*List Type 1 */
	Declare @BenefitName as Varchar(100) = ''

		Declare @EmailBody as varchar(Max)
		Declare @ImageFiles as varchar(8000)
		Declare @SendEmailTo as Varchar(8000)  
		Declare @eSubject as Varchar(500)

		Declare @ETSIdentifier Varchar(10)
		Declare	@TPolicy Varchar(10)	
		Declare	@TDIV Varchar(5)	
		Declare	@TEmployerName Varchar(8000)	

		Declare	@TName Varchar(50)
		Declare	@EmailContact Varchar(8000)


	/******************************************************
	SAFE MODE: External Emails should only send from PRODUCTION
	******************************************************/
	if (@SAFEMODE = 1 and [DBO].[mapIsValidEmails](@SAFEMODE_SendTo) = 1) or (@SAFEMODE = 0 and @ProdEnviorment = 1)
	Begin 
		-- Select * from #TmpList
		while @CurRowNUMBER <=  @MaxRowNUMBER
		Begin	

				Set @EmailBody = ''
				set @ImageFiles = ''
				Set @BCC_BusinessDL_SendTo  = ''

				Select 
					@TPolicy = PolicyNumber,
					@TDIV = DIV,
					@TEmployerName = EmployerName,
					@ETSIdentifier = ETSIdentifier,
					@TName = TName
				from #TmpSendList where RowNum = @CurRowNUMBER
				
				set @eSubject = (Select isnull(EmailSubject,'') from EmailTemplatesPEL where TemplateName = @TName)
				set	@EmailContact 	= (Select isnull(ContactEmail,'') from #TmpSendList where RowNum = @CurRowNUMBER)
		

				Exec sp_Get_EOI_PEL_Email_Body @intClientID, @intJobID, @ETSIdentifier, @TPolicy, @TEmployerName, @TName, @EmailContact, @EmailBody OUTPUT, @ImageFiles OUTPUT

				/********************************* 
				Validate PLAN ADMIN Email Contact
				*********************************/
				--if @TName Like 'PA_EOI%' and (isnull(@EmailContact,'') NOT LIKE '%_@__%.__%' or isnull(@EmailContact,'') Like '%@@%'or isnull(@EmailContact,'') Like '%[=,!?\|/&]%')

				if @TName Like 'PA_EOI%' and [DBO].[mapIsValidEmails](@EmailContact) = 0 
				Begin
					set @eSubject = 'NEED TO IDENTIFY PLAN ADMIN  --- '+ @eSubject  
					set @EmailContact =  @BusinessDL_SendTo
				End 


				if (@SAFEMODE = 1 and  isnull(@SAFEMODE_SendTo,'') LIKE '%_@__%.__%' and isnull(@SAFEMODE_SendTo,'') not Like '%@@%')
				Begin 

					set @eSubject = @eSubject + ' >> ' + @EmailContact 
					set @SendEmailTo =  @SAFEMODE_SendTo

				End Else 
				Begin 				
					set @SendEmailTo = @EmailContact
					set @BCC_BusinessDL_SendTo = @BusinessDL_SendTo
				End 

				/************************
				Attach Files if required 
				************************/

				If @TName = 'PA_EOI_FYI_Attached' 
				Begin 
					 Set @ImageFiles = ISNULL(@ImageFiles,'') + ',' + (
						Select Distinct
						MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + @TPolicy + '-' + @TDIV + ISNULL(MFC.FileNameSuffix,'') as FileName
						From mapFileCreator MFC
						Inner Join mapFieldFormats MFF
							on MFC.mapFileFormatsID = MFF.mapFileFormatsID
						Inner Join mapTables MT
							on MFF.mapTablesID = MT.mapTablesID
						Where	MFC.mapJobsID = @intJobID
						And	MFC.mapFileCreatorStandardID IS NULL
						And	MFC.mapFileFormatsID IS NOT NULL
						And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
						And MFC.BurstSP = 'sp_FC_get_FileCreator_Paramaters_ETSEMail_FYI_List'
						)
				End 

				If @TName = 'PA_EOI_Action_Required_Attached' 
				Begin 
					  Set @ImageFiles = ISNULL(@ImageFiles,'') + ',' + (
						Select Distinct
						MFC.FileDirectory + ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + @TPolicy + '-' + @TDIV + ISNULL(MFC.FileNameSuffix,'') as FileName
						From mapFileCreator MFC
						Inner Join mapFieldFormats MFF
							on MFC.mapFileFormatsID = MFF.mapFileFormatsID
						Inner Join mapTables MT
							on MFF.mapTablesID = MT.mapTablesID
						Where	MFC.mapJobsID = @intJobID
						And	MFC.mapFileCreatorStandardID IS NULL
						And	MFC.mapFileFormatsID IS NOT NULL
						And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
						And MFC.BurstSP = 'sp_FC_get_FileCreator_Paramaters_ETSEMail_Action_Required'
						)
				End 


				/************************
				Load to EMAIL Send Table 
				************************/
				insert into ETS_EOI_EmailsToSend
              	(	
					mapJobID,
					DataLoadDate,
					RowNumber,

					EmailTo,	
					FileName,
					FileCompression,
					EmailTypeID,
					EmailBcc,
					EmailSubject,	
					EmailBody
				)

				Select
                
				@intJobID,
                GetDate() as DataLoadDate,     
				@CurRowNUMBER as RowNUMBER,

				@SendEmailTo as EmailTo,
				@ImageFiles as FileName,
				0 as FileCompression,
				13 as EmailTypeID,
				@BCC_BusinessDL_SendTo as EmailBcc,
				@eSubject AS EmailSubject,
				@EmailBody as EmailBody

				Set @CurRowNUMBER = @CurRowNUMBER + 1

		End 

		Drop table #TmpSendList
	End 
	else
	Begin
		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)   
	
		-- Store the Error Message in the var    
		SELECT @varMessage = 'Error Using Email Burst - Safe Mode Settings: (ProdEnv, SafeMode, @SAFEMODE_SendTo )' + Cast(@ProdEnviorment as varchar)  + ', ' + Cast(@SAFEMODE as varchar) + ', ' + isnull(@SAFEMODE_SendTo,'')     
	
		 --This will Raise the Error with the SP Name :: Error Message Set Above    
		SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    

		RAISERROR(@varMessage, 16, 1) 
	End

END TRY    
/*************************************************************************    
*************************************************************************/  
BEGIN CATCH    
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)   
    
 -- Store the Error Message in the var    
 SELECT @varMessage = 
'Error Message is: ' + ERROR_MESSAGE() + 
'
Error At Line:' + Cast(ERROR_LINE()  as varchar)    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 --SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
    
 /*************************************************************************    
 Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0    
    
RAISERROR(@varMessage, 16, 1)    
END CATCH
Go
DBA.StageToDBO
GO
