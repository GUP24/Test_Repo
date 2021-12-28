Create Procedure stage.sp_get_EmailList_Burst_TysonHourly_232
	(
		@intJobID int
	)

As
Begin

/*************************************************************************
Purpose : Returns list of files and Email to addresses for Tyson Hourly Burst report
Inputs :
Returns : None
Created : 8/14/2019
History :

*************************************************************************/

	DECLARE @varMessage  varchar(255)    
	DECLARE @varSPName  varchar(50)    
	Declare @vcRegValue    varchar(255)   

	Declare @intClientID as int
	Declare @intPEL_MaxListSize as int
	Declare @intJobRunLogID as int

	SET @varSPName  = OBJECT_NAME(@@PROCID)  

	select @intClientID = mapEmployersID
	from mapJobs
	where mapjobsID = @intJobID

	select @intPEL_MaxListSize = Cast(Value as int) 
	From mapJobsRegistry 
	where MapJobsID = @intJobID 
	and KeyValue = 'PEL_MaxListSize'

	select @intJobRunLogID = Cast(Value as int) 
	From mapJobsRegistry 
	where MapJobsID = @intJobID 
	and KeyValue = 'CurrentJobRunLogID'

	Declare @SAFEMODE as bit = 1
	Declare @ProdEnviorment as bit = 0
	Declare @SAFEMODE_SendTo as varchar(8000)
	Declare @BCC_BusinessDL_SendTo as varchar(8000) 
	declare @DatabaseName varchar(255)

	select @SAFEMODE_SendTo = value 
	from mapJobsRegistry 
	where Keyvalue = 'varEmail_Burst_SendTo_SAFEMODE' 
	and mapJobsID = @intJobID

	select @DatabaseName = DatabaseName 
	from mapServerAddresses 
	where mapServerAddressesID = 1
	
	if @DatabaseName = 'MapperP'
		Set @ProdEnviorment = 1
	Else 
		Set @ProdEnviorment = 0
 
	if @ProdEnviorment = 1 and  isnull(@SAFEMODE_SendTo,'') = ''
		Set @SAFEMODE = 0
	Else 
		Set @SAFEMODE = 1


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

declare @intSourceJobsID int

select @intSourceJobsID = convert(int,Value)
from mapjobsregistry
where mapjobsid = @intjobID
and keyvalue = 'SourceJobID'

declare @DivisionNumbers table (
DivisionNumber varchar(10)
)

insert into @DivisionNumbers
select distinct Field31
from dataioGeneric_232 Data
where Data.mapjobid = @intSourceJobsID
and Data.mapDirectionFlag = 0 
And Data.mapErrorCode Is Null 
and Data.mapRecordType = 'B'   
and Data.Field69 = 'H'


	if (@SAFEMODE = 1 and [DBO].[mapIsValidEmails](@SAFEMODE_SendTo) = 1) or (@SAFEMODE = 0 and @ProdEnviorment = 1)
	Begin 


		Declare @ResSet Table (
				  FilePath Varchar(1000),
				  FileName Varchar(2000),
				  EmailTo VarChar (1000),
				  FileCompression Int,
				  EmailTypeID Int,
				  EmailBcc VarChar (1000),
				  EmailSubject VarChar (1000),
				  EmailBody varchar(1000))

	Insert Into @ResSet 
	Select Distinct 		
		RC.ExportPathPrefix,
		IsNull (C.Field5,Replace (RC.ExportPath,'.xls','_' + Replace (C.Field2,',','_') + '.xls')) As FileName,
		c.Field4,
		IsNull (RC.mapJobFileCompressionID,0),
		13,
		'',
		S.Content,
		EB.Content

	From mapJobSSRSReportParameter p 
	Inner Join mapJobSSRSReportConfig RC 	
	On	RC.mapJobID = P.mapJobID 	
		And	RC.mapSSRSReportID = P.mapSSRSReportID
	Inner Join mapJobDataConfig C
		On	C.mapJobID = P.mapJobID
		And	C.mapJobDataConfigDetailID = P.BurstmapJobDataConfigDetailID
	inner join mapJobsRegistry jr
		on c.mapJobID = jr.mapJobsID
			and jr.KeyValue = 'MultipleDivisionsEmailDistributionList'
	inner join @DivisionNumbers Data
		on Data.DivisionNumber = c.Field1
			and ltrim(rtrim(c.Field4)) != jr.Value
	Inner Join mapJobSSRSReportParameter RP
		On	RP.mapJobId = RC.mapJobId
		And	RP.mapSSRSReportId = RC.mapSSRSReportId
	inner join mapJobsEmailBodySubjectToMappings MAP
		on MAP.mapJobsId = @intJobID
	inner join mapJobsEmailSubject S
		on MAP.emailSubjectID = S.emailSubjectID
	inner join mapJobsEmailBody EB
		on MAP.emailBodyID = EB.emailBodyID
	Where	p.mapJobID = @intJobId

	union

	Select Distinct 		
		RC.ExportPathPrefix,
		IsNull (C.Field5,Replace (RC.ExportPath,'.xls','_Multiple.xls')) As FileName,
		c.Field4,
		IsNull (RC.mapJobFileCompressionID,0),
		13,
		'',
		S.Content,
		EB.Content
	From mapJobSSRSReportParameter p 
	Inner Join mapJobSSRSReportConfig RC 	
	On	RC.mapJobID = P.mapJobID 	
		And	RC.mapSSRSReportID = P.mapSSRSReportID
	Inner Join mapJobDataConfig C
		On	C.mapJobID = P.mapJobID
		And	C.mapJobDataConfigDetailID = P.BurstmapJobDataConfigDetailID
	inner join mapJobsRegistry jr
		on c.mapJobID = jr.mapJobsID
			and jr.KeyValue = 'MultipleDivisionsEmailDistributionList'
	inner join @DivisionNumbers Data
		on Data.DivisionNumber = c.Field1
			and ltrim(rtrim(c.Field4)) = jr.Value
	Inner Join mapJobSSRSReportParameter RP
		On	RP.mapJobId = RC.mapJobId
		And	RP.mapSSRSReportId = RC.mapSSRSReportId
	inner join mapJobsEmailBodySubjectToMappings MAP
		on MAP.mapJobsId = @intJobID
	inner join mapJobsEmailSubject S
		on MAP.emailSubjectID = S.emailSubjectID
	inner join mapJobsEmailBody EB
		on MAP.emailBodyID = EB.emailBodyID
	Where	p.mapJobID = @intJobId

	update @ResSet
	set EmailSubject = replace(EmailSubject,'encryptme','') + ' -- ' + EmailTo 
	where @SAFEMODE = 1 
		and  isnull(@SAFEMODE_SendTo,'') LIKE '%_@__%.__%' 
		and isnull(@SAFEMODE_SendTo,'') not Like '%@@%'


	update @ResSet
	set EmailTo = @SAFEMODE_SendTo
	where @SAFEMODE = 1 
		and  isnull(@SAFEMODE_SendTo,'') LIKE '%_@__%.__%' 
		and isnull(@SAFEMODE_SendTo,'') not Like '%@@%'


/******************************************************************                        
 Email Burst logging                        
*******************************************************************/                        
                
		declare @MaxFileNameLength int = 255                

		Declare @Output Table (
				  FileName Varchar(2000),
				  FileNameSplit1 varchar(255),
				  FileNameSplit2 varchar(255),
				  FileNameSplit3 varchar(255),
				  FileNameSplit4 varchar(255),
				  FileNameSplit5 varchar(255),
				  FileNameSplit6 varchar(255),
				  FileNameSplit7 varchar(255),
				  FileNameSplit8 varchar(255),
				  FileNameSplit9 varchar(255),
				  FileNameSplit10 varchar(255),
				  FileNameSplit11 varchar(255),
				  FileNameSplit12 varchar(255),
				  FileNameSplit13 varchar(255),
				  FileNameSplit14 varchar(255),
				  FullFileName varchar(3000),
				  EmailTo VarChar (1000),
				  FileCompression Int,
				  EmailTypeID Int,
				  EmailBcc VarChar (1000),
				  EmailSubject VarChar (1000),
				  EmailBody varchar(1000),
				  FileNameLength int)

		insert into @Output
		(
			FileName,
			FullFileName,
			EmailTo,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody
		)
		Select Distinct
			Stuff ((Select (',' + FileName)                                                                  
			From @ResSet R2
			Where R.EmailTo = R2.EmailTo
				and R.EmailSubject = R2.EmailSubject
			For XML Path('')) ,1,1,'') As FileName,
			Stuff ((Select (',' + FilePath + FileName)                                                                  
			From @ResSet R2
			Where R.EmailTo = R2.EmailTo
				and R.EmailSubject = R2.EmailSubject
			For XML Path('')) ,1,1,'') As FullFileName,
			EmailTo,
			FileCompression,
			EmailTypeID,
			EmailBcc,
			EmailSubject,
			EmailBody
		From @ResSet R
		Where R.FileName Is Not Null

		update @Output
		set FileNameLength = len(FileName)

		update @Output
		set FileNameSplit1 = left(fileName,@MaxFileNameLength)
		where FileNameLength > 0


		update @Output
		set FileNameSplit2 = substring(fileName,@MaxFileNameLength+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength

		update @Output
		set FileNameSplit3 = substring(fileName,@MaxFileNameLength*2+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*2

		update @Output
		set FileNameSplit4 = substring(fileName,@MaxFileNameLength*3+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*3

		update @Output
		set FileNameSplit5 = substring(fileName,@MaxFileNameLength*4+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*4

		update @Output
		set FileNameSplit6 = substring(fileName,@MaxFileNameLength*5+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*5

		update @Output
		set FileNameSplit7 = substring(fileName,@MaxFileNameLength*6+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*6

		update @Output
		set FileNameSplit8 = substring(fileName,@MaxFileNameLength*7+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*7

		update @Output
		set FileNameSplit9 = substring(fileName,@MaxFileNameLength*8+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*8

		update @Output
		set FileNameSplit10 = substring(fileName,@MaxFileNameLength*9+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*9

		update @Output
		set FileNameSplit11 = substring(fileName,@MaxFileNameLength*10+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*10

		update @Output
		set FileNameSplit12 = substring(fileName,@MaxFileNameLength*11+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*11

		update @Output
		set FileNameSplit13 = substring(fileName,@MaxFileNameLength*12+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*12

		update @Output
		set FileNameSplit14 = substring(fileName,@MaxFileNameLength*13+1,@MaxFileNameLength)
		where FileNameLength > @MaxFileNameLength*13



		Insert Into ArchiveDataIOGeneric_232History (                        
		 mapJobID,                        
		 mapJobRunLogID,                        
		 mapDirectionFlag,                        
		 mapSystemID,                        
		 mapClientID,                        
		 mapRecordType,                        
		 mapActionCode,                        
		 mapErrorCode,     
		 mapArchiveBeginLogID,
		 mapArchiveEndLogID,
		 mapArchiveIsCurrent,
		 mapArchiveIsDeleted,                   
		 KeyField1,                        
		 KeyField2,                        
		 KeyField3
		,Field1
		,Field2
		,Field3
		,Field4
		,Field5
		,Field6
		,Field7
		,Field8
		,Field9
		,Field10
		,Field11
		,Field12
		,Field13
		,Field14
		,Field15
		,Field16
		,Field17
		,Field18
		,Field19
		,Field20
		)                        
      
			  Select Distinct                      
		 @intJobID,              -- mapJobID                      
		 @intJobRunLogID,            -- mapJobRunLogID          
		 0,                -- mapDirectionFlag                      
		 0,             -- mapSystemID                      
		 @intClientID,             -- mapClientID                                 
		 'E',               -- mapRecordType                                   
		 NULL,               -- mapActionCode  
		 null,				-- mapErrorCode      
		 @intJobRunLogID,	-- mapArchiveBeginLogID
		 @intJobRunLogID,  -- mapArchiveEndLogID
		 1, -- mapArchiveIsCurrent
		 0, -- mapArchiveIsDeleted               
		 left(FileName,255),     -- KeyField1                  
		 EmailTo, -- KeyField2                  
		 EmailSubject, -- KeyField3                  
		 EmailTo,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		EmailSubject,
		EmailBody,
		FileNameSplit1,
		FileNameSplit2,
		FileNameSplit3,
		FileNameSplit4,
		FileNameSplit5,
		FileNameSplit6,
		FileNameSplit7,
		FileNameSplit8,
		FileNameSplit9,
		FileNameSplit10,
		FileNameSplit11,
		FileNameSplit12,
		FileNameSplit13,
		FileNameSplit14
 	From @Output R

	select EmailTo,
		FullFileName as FileName,
		FileCompression,
		EmailTypeID,
		EmailBcc,
		EmailSubject,
		EmailBody
	from @Output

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
End
GO

Exec DBA.StageToDBO
Go
