set QUOTED_IDENTifIER  OFF    set ANSI_nullS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_Employer') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_Employer
GO


/********************************************************************

Name: cfg_Copy_Employer

Date created: 06/12/2002

Function Description: To copy Employer Custom Messages
                      
Parameters: 

            SourceSvrID  int         Source Server ID in stp_S_CampusDatabaseName
            DestSvrID    int         Destination Server ID in stp_S_CampusDatabaseName
            SourceID     int         EmployerID to copy from.
            DestName     varchar(50) New name to copy to. 
            DestFedID    int         Federal ID of new employer
            DestUniqKey  varchar(8)  Unique Key field fOR new employer
            AuditLogonID int         Value to fill the AuditLogonID field with. 

Output Parameter: 

            Message      nvarchar(255)
            This will contain  : "Job 123456" 
            if the job failed a business rule or validation, this will also contain the errOR number and text from CNF_CopyMessages_SYS.
            if the job encountered a SQL Server errOR, this will also contain the SQL Server @@ERROR value  and the errOR description from master.[dbo].sysmessages.
             
            NewEmployersID int   ID of the new employer just created

            RetVal   
                0=Completed OK
                1=Failed 


Modification History:
Date			Modified By		Description
1/8/2003 		Yogesh P		 Changed procedure for Version 5.0 complaince, new columns added to the Employers table
1/9/2003 		Yogesh P		Changed PersonStatus statement for additional columns. Removed field from EmployersFeatures statement
2/28/2003		 yogsh			Changed the EmployerUserPassword statement to remove ProcessFlag
3/6/2003 		yogesh 			Added the TaxStatusFlag to the Copy statement.
3/1/2004		yogesh			added new fields as a part of 5.5 release
3/16/2004		Subhash		Added changes due to new coulmn "ShowCurrentBenefitOnAEFlag" to employers table
3/2/2005		yogesh			fixed the groupemployer problem on "Self as Group" case. TD 3236
3/4/2005		yogesh			certain fields of 6.0 were never added to the copy. I am adding those fields over to the copy.
3/27/2009		Subhash			Employers table new fileds added to this procedure
********************************************************************/
create procedure dbo.cfg_Copy_Employer (
    @SourceSvrID    int, 
    @DestSvrID      int,
    @SourceID       int, 
    @DestName       varchar(50),
    @DestFedID      int, 
    @DestUniqKey    varchar(8),
    @AuditLogonID   int,
    @NewEmployersID int           output, 
    @JobNumber      int           output,
    @Message        nvarchar(255) output, 
    @RetVal         tinyint       output
)

 

as

declare @Error                       int
declare @SourceDB                    varchar(160)
declare @DestDB                      varchar(160)
declare @Status                      int

declare @Stmt                        nvarchar(750)
declare @Cmd                         nvarchar(4000)

declare @Paramdef                    nvarchar(127)

declare @Result                      int
declare @GroupEmployerTypeFlag       int
declare @GroupEmployerID             int
declare @NewGroupEmployerID          int
declare @EmpFeatureRecordID          int
declare @NewEmpFeatureRecordID       int

declare @ConfigID                    varchar(50)

declare @NewChildID                  int
declare @NewConfigID                 int

declare @MessageNum                  int
declare @Myname                      varchar(50)

declare @AdminEmailID varchar(50)
declare @AdminEmailName varchar(50)
declare @Str1 varchar(10)
/* declare some variables to hold the EmployerUserPassword values */
declare @WrEmployerUserPwdID         int


declare @StartTrans                  int
Declare @ConfigGroupID 	int
set @StartTrans = @@TRANCOUNT

set NOCOUNT ON
set @Str1  = 'Null'

set @MyName = Object_Name(@@ProcID)
set @Status = 0

/* resolve the serverids to database names */
exec dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@SourceSvrID, @CampDBName=@SourceDB output

exec dbo.stp_S_CampusDatabaseName @CNFServerInfoID=@DestSvrID, @CampDBName=@DestDB output

if @StartTrans = 0
    begin transaction @MyName

/* check parameters */

if (@SourceID is null or @SourceDB='' or @DestDB='' or @AuditLogonID is null or @DestName is null or @DestFEdID is null) 
    begin
        select @Status = 1
        set @Messagenum = 4
        goto error_handler
    end

	Select @ConfigGroupID = CNFGroupID from CNF_Logon Where CNFLogonID = @AuditLogonID
	
   /* Make sure the source employer exist  */
	set @Stmt=N''+' select top 1 @result=EmployersID, @GroupEmployerTypeFlag=GroupEmployerTypeFlag, @GroupEmployerID=GroupEmployerID from ['+ltrim(@SourceDB)+'].[dbo].[Employers] where EmployersID=' + ltrim(@SourceID) + ' ' 	            
   set @Paramdef=N' @result int output, @GroupEmployerTypeFlag int output, @GroupEmployerID int output ' 
   exec sp_executesql @Stmt, @Paramdef, @Result output, @GroupEmployerTypeFlag output, @GroupEmployerID output

    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

   if @Result is null 
      begin

        /* Source or destination employer does not exist */
        select @Status = 1
        set @Messagenum = 2
        goto error_handler
   
      end

    if @SourceSvrID <> @DestSvrID and @GroupEmployerTypeFlag = 1
    begin
        /* employer in a group must be on the same server */
        set @Status = 1
        set @MessageNum = 24
        goto error_handler
    end

   /*check that destination employer doesn't already exist*/
   set @Stmt=N''+' set @result= (select top 1 EmployersID from ['+ltrim(@DestDB)+'].[dbo].[Employers] where upper(RTRIM(LTRIM(Name)))=' + char(39) + upper(ltrim(rtrim(@DestName))) + char(39) + ')' 	            
   set @Paramdef=N' @result int output ' 
   exec sp_executesql @Stmt, @Paramdef, @Result output

    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

   if @Result is not null 
      begin

        /* Destination employer already exists */
        select @Status = 1
        set @Messagenum = 14
        goto error_handler
   
      end

   /* check that data exists in CNF_ClientsetupInfo */
   set @Stmt=N''+' set @result= (select top 1 ConfigID from ['+ltrim(@SourceDB)+'].[dbo].[Employers] where EmployersID=' + ltrim(@SourceID) + ')' 	            
   set @Paramdef=N' @result int output ' 
   exec sp_executesql @Stmt, @Paramdef, @ConfigID output

    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

   /* Do work */

-- Process CNF_ClientsetupInfo 

    /* get a new id */
    set @Stmt= N'' + ' set @result= (select (max(CNFClientID) + 1) as MaxID from CNF_ClientsetupInfo with(READUNCOMMITTED) )'
    set @Paramdef=N' @result int output ' 
    exec sp_executesql @Stmt, @Paramdef, @NewConfigID output

    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

   /* insert the record */
	/** ConfigStatusID was previously hardcoded to 1,New logic does not require hardcoding.New client will have same status as the source client  1/8/2003 Yogesh**/
    set @Cmd = N'' + 'insert into CNF_ClientsetupInfo ( CNFClientID, CNFsetupStartDate, CNFClientName, CNFConfigStatusID, AuditLogonID, CNFsetupEndDate, CNFContactFirstName, CNFContactMiddleName, CNFContactLastName, CNFContactPhone, CNFContactEmail'
                   + ') select ' 
                   + ltrim(@NewConfigID) + ' as CNFClientID, ' 
                   + char(39) + ltrim(Month(GETDATE())) + '/' + ltrim(Day(getdate())) + '/' + ltrim(Year(GETDATE())) + char(39) + ' as CNFsetupStartDate, '
                   + char(39) + @DestName + char(39) + ' as CNFClientName, '
                   + 'CNFConfigStatusID, '
                   + ltrim(@AuditLogonID) + ' as AuditLogonID, '
                   + 'CNFsetupEndDate, CNFContactFirstName, CNFContactMiddleName, CNFContactLastName, CNFContactPhone, CNFContactEmail '

    set @Cmd = @Cmd + ' from CNF_ClientSetupInfo where CNFClientID=' + ltrim(@ConfigID)

    exec sp_executesql @Cmd

    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    if @GroupEmployerTypeFlag = 0
    begin
        /* get the next primary key */
        set @Stmt=N''+' set @result= (select isnull((max(GroupEmployerID) + 1), 1) as MaxID from [' + @DestDB + '].[dbo].[GroupEmployer] with(READUNCOMMITTED) )'
        set @Paramdef=N' @result int output ' 
           
        exec sp_executesql @Stmt, @Paramdef, @NewGroupEmployerID output
        /* Check For an Error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

		/* The AdminEmailID and AdminEmailName fields have been added to this statement as these fields have been moved from the Employers table to the 
			GroupEmployer table. -- 08/27/2002 -- Yogesh P -- Change Request By : Pradeep */
			
		Set @Stmt = N''+' Select @AdminEmailID = AdminEmailID,@AdminEmailName = AdminEmailName from ['+ltrim(@SourceDB)+'].[dbo].[GroupEmployer] Where 
			GroupEmployerID = (Select GroupEmployerID from ['+ltrim(@SourceDB)+'].[dbo].[Employers] Where EmployersID = '+ltrim(@SourceID)+')'+''
		Set @Paramdef = N' @AdminEmailID varchar(50) Output, @AdminEmailName varchar(50) Output '
		Exec sp_executesql @Stmt,@Paramdef,@AdminEmailID Output, @AdminEmailName Output
		/* Check For an Error */
                select @Error = @@ERROR
                if ( @Error<>0 )
                begin
                    select @Status=10
                    goto error_handler
                end
                
        set @cmd = N'' + 'insert into [' + @DestDB + '].[dbo].[GroupEmployer] (GroupEmployerID, GroupEmployerName, UseGroupEmployerLogoFlag, UseBALogoFlag, 
        									AdminEmailID,AdminEmailName,
        								ConfigID, AuditLogonID) values ('
                       + ltrim(@NewGroupEmployerID) + ', '
                       + char(39) + replace(@DestName, '''', '''''''') + char(39) + ', '
                       + '0, '
                       + '1,'+isnull('"'+ltrim(@AdminEmailID)+'"',@Str1)+','+isnull('"'+ltrim(@AdminEmailName)+'"',@Str1)+', 
                       '+ ltrim(@ConfigGroupID) + ', '
                       + ltrim(@AuditLogonID) + ' '
                       + ') '

        exec sp_executesql @Cmd
        /* Check For an Error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        set @cmd = N'' + 'declare sumCursor cursor FAST_FORWARD for select EmpFeatureRecordID from [' + @SourceDB + '].[dbo].[EmployersFeatures] where EmployersID = 0 and GroupEmployerID = ' + ltrim(@GroupEmployerID) + ' '

        exec sp_executesql @Cmd
        /* Check For an Error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        open sumCursor

        fetch next from sumCursor into @EmpFeatureRecordID

        while @@FETCH_STATUS = 0
        begin
            
            set @Stmt=N''+' set @result= (select isnull((max(EmpFeatureRecordID) + 1), 1) as MaxID from [' + @DestDB + '].[dbo].[EmployersFeatures] with(READUNCOMMITTED) )'
            set @Paramdef=N' @result int output ' 
               
            exec sp_executesql @Stmt, @Paramdef, @NewEmpFeatureRecordID output
            /* Check For an Error */
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end
				/** Removed FeaturesDescription **/
            set @cmd = N'' + 'insert into [' + @DestDB + '].[dbo].[EmployersFeatures] ( EmpFeatureRecordID, EmployersID, GroupEmployerID, eeFeaturesID, EmployersFeaturesName, FeaturesDisplayOrder,AuditLogonID,EmployersShortFeatureName) '
                           + 'select '
                           + ltrim(@NewEmpFeatureRecordID) + ' as EmpFeatureRecordID, '
                           + '0 as EmployersID, '
                           + ltrim(@NewGroupEmployerID) + ' as GroupEmployersID, '
                           + 'eeFeaturesID, EmployersFeaturesName, FeaturesDisplayOrder, '
                           + ltrim(@AuditLogonID) + ' as AuditLogonID,EmployersShortFeatureName '
                           + 'from [' + @SourceDB + '].[dbo].[EmployersFeatures] '
                           + 'where EmpFeatureRecordID = ' + ltrim(@EmpFeatureRecordID) + ' '

            exec sp_executesql @Cmd

            /* Check For an Error */
            select @Error = @@ERROR
            if ( @Error<>0 )
            begin
                select @Status=10
                goto error_handler
            end

            fetch next from sumCursor into @EmpFeatureRecordID

        end

        close sumCursor
        deallocate sumCursor
        
    end
    else
    begin
        set @NewGroupEmployerID = @GroupEmployerID 
    end

    /* get the next primary key */
    set @Stmt=N''+' set @result= (select isnull((max(EmployersID) + 1), 1) as MaxID from [' + @DestDB + '].[dbo].[Employers] with(READUNCOMMITTED) )'
    set @Paramdef=N' @result int output ' 
           
    exec sp_executesql @Stmt, @Paramdef, @NewEmployersID output
    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    /* write the employers record*/
    /* The AdminEmailID and AdminEmailName fielkds have been removed from this statement as 
    they have been moved to the GroupEmployer table  -- 8/27/2002 Yogesh P Change Request By Pradeep */
    /* New fields added for 5.0 -- 1/8/2003 Yogesh **/
    set @Cmd = N'' + 'insert into [' + @DestDB  + '].[dbo].[Employers] ( 
                   	EmployersID,ConfigID, Name,FedID,GroupEmployerID,
                   	CurrentBenefitFlag, BeneficiaryShowFlag, DependentShowFlag, EncryptPasswordFlag, DomesticPartnerFlag, AddressChangeFlag, ShowPremiumCostFlag, 
                   	ReinstatementMaxDays, NotReinStatementMaxDays, LogonSecurityFlag, AutomaticDependentCovFlag, UserIDPWDChangeFlag, FORcedSeqStepFlag, AddlDependentDataFlag,
                   	CEnsusLoadUserFlag, DefaultUserPwdFlag, GroupEmployerTypeFlag, TemplateFlag, CYBenefitSummaryTemplate, NYBenefitSummaryTemplate, 
                   	SalaryIllustrationFlag, SignatureTypeFlag, CurrentBenefitShowFlag , HomePageMessage, HomePageColor, FromEmailName, FromEmailID, SICCode, BenefitBankType, 
                   	BenefitBankDescription,AddlDepCustodialDataFlag,AddlDepEmpInfoDataFlag,AddlDepHealthDataFlag,AddlDepMailDataFlag,AddlDepSchoolDataFlag,TaxStatusFlag,  
                   	AuditLogonID,CYtoNYBenefitFlag,FlexCreditUsageFlag,FlexCreditName,FlexUpdateFlag,EarnedCreditsDisplayFlag,AllocatedCreditsDisplayFlag,RemainingCreditsDisplayFlag,
                   	FlexSysProcessFlag,ShowCurrentBenefitOnAEFlag,UniqueKey,SignOnType,BICType,BICUrl, EditQLEEffectiveDate, ClientPremiumFlag, SignOnKey, SignOnEncryptionType, 
					InitializationVector, AllowDependentVerificationFlag, FutureEventsFlag, ShowEmployeeID, DependentSSNFlag)
                   	select ' 
                   + ltrim(@NewEmployersID) + ' as EmployersID, ' 
                   + char(39) + ltrim(@NewConfigID) + char(39) + ' as ConfigID, ' 
                   + char(39) + @DestName + char(39) + ' as Name, ' 
                   + ltrim(@DestFedID) + ' as FedID, ' 
                   + ltrim(@NewGroupEmployerID) + ' as GroupEmployerID, '
                   + 'CurrentBenefitFlag, BeneficiaryShowFlag, DependentShowFlag, EncryptPasswordFlag, DomesticPartnerFlag, AddressChangeFlag, ShowPremiumCostFlag, '
                   + 'ReinstatementMaxDays, NotReinStatementMaxDays, LogonSecurityFlag, AutomaticDependentCovFlag, UserIDPWDChangeFlag, FORcedSeqStepFlag, AddlDependentDataFlag, '
                   + 'CEnsusLoadUserFlag, DefaultUserPwdFlag, GroupEmployerTypeFlag, TemplateFlag, CYBenefitSummaryTemplate, NYBenefitSummaryTemplate, '
                   + 'SalaryIllustrationFlag, SignatureTypeFlag, CurrentBenefitShowFlag , HomePageMessage, HomePageColor, FromEmailName, FromEmailID, SICCode, BenefitBankType, '
                   + 'BenefitBankDescription,AddlDepCustodialDataFlag,AddlDepEmpInfoDataFlag,AddlDepHealthDataFlag,AddlDepMailDataFlag,AddlDepSchoolDataFlag,TaxStatusFlag, '
                   + ltrim(@AuditLogonID) + ' as AuditLogonID,CYtoNYBenefitFlag,FlexCreditUsageFlag,FlexCreditName,FlexUpdateFlag,EarnedCreditsDisplayFlag,AllocatedCreditsDisplayFlag,
                   RemainingCreditsDisplayFlag,FlexSysProcessFlag,ShowCurrentBenefitOnAEFlag,'
    if @DestUniqKey is not null
        set @Cmd = @Cmd + char(39) + @DestUniqKey + char(39) + ' as UniqueKey '
    else
        set @Cmd = @Cmd + 'null as UniqueKey '

    set @Cmd = @Cmd + ',SignOnType,BICType,BICUrl, EditQLEEffectiveDate, ClientPremiumFlag, SignOnKey, SignOnEncryptionType, InitializationVector, AllowDependentVerificationFlag, 
					FutureEventsFlag, ShowEmployeeID, DependentSSNFlag 
    		from [' + @SourceDB + '].[dbo].[Employers] where EmployersID=' + ltrim(@SourceID) + ' ' 

    exec sp_executesql @Cmd

    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

-- Process EmployerUserPassword
    set @Cmd=N''+ 'declare sumCursor cursor fast_forward for select EmployerUserPwdID from [' + @SourceDB + '].[dbo].[EmployerUserPassword] where EmployersID=' + ltrim(@SourceID )

    exec sp_executesql @Cmd

    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

    open sumCursor

    /* get the values */
    fetch next from sumCursor into @WrEmployerUserPwdID


    while @@FETCH_STATUS = 0
    begin  

        /* get the next primary key */
        set @Stmt=N''+' set @result= (select isnull((max(EmployerUserPwdID) + 1), 1) as MaxID from [' + @DestDB + '].[dbo].[EmployerUserPassword] with(READUNCOMMITTED) )'
        set @Paramdef=N' @result int output ' 
        exec sp_executesql @Stmt, @Paramdef, @NewChildID output

        /* Check For an Error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end

        /* write the employers record*/
        /** 2/28/2003 START **/
        set @Cmd= N'' + 'insert into [' + @DestDB  + '].[dbo].[EmployerUserPassword] ( EmployerUserPwdID, EmployersID, UserPasswordID,  UserPasswordFlag,  AuditLogonID ) select ' 
                      + ltrim(@NewChildID) + ' as EmployerUserPwdID, ' 
                      + ltrim(@NewEmployersID) + ' as EmployersID, ' 
                      + 'UserPasswordID, UserPasswordFlag, ' 
                      + ltrim(@AuditLogonID) + ' as AuditLogonID '
                      + 'from [' + @SourceDB + '].[dbo].[EmployerUserPassword] where EmployersID=' + ltrim(@SourceID ) + ' '
                      + 'and EmployerUserPwdID = ' + ltrim(@WrEmployerUserPwdID)
 				/** 2/28/2003 END **/
        exec sp_executesql @Cmd

        /* Check For an Error */
        select @Error = @@ERROR
        if ( @Error<>0 )
        begin
            select @Status=10
            goto error_handler
        end
                            
        /* get the values */
        fetch next from sumCursor into @WrEmployerUserPwdID

    end

    deallocate sumCursor

-- Process EmployerSalaryLabel

    /* write the employers salary label record */
    set @Cmd = N'' + 'insert into [' + @DestDB  + '].[dbo].[EmployerSalaryLabel] (  '
                   + 'EmployersID,  AuditLogonID, Salary1Label, Salary2Label, Salary3Label, Salary4Label, Salary5Label, Salary6Label, Salary7Label '
                   + ') '
                   + ' select '
                   + ltrim(@NewEmployersID) + ' as EmployersID, ' 
                   + ltrim(@AuditLogonID) + ' as AuditLogonID, '
                   + 'Salary1Label, Salary2Label, Salary3Label, Salary4Label, Salary5Label, Salary6Label, Salary7Label '
                   + 'from [' + @SourceDB + '].[dbo].[EmployerSalaryLabel] where EmployersID=' + ltrim(@SourceID ) + ' '

    exec sp_executesql @Cmd

    /* Check For an Error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end
 
-- Process NextYearSalLabels
    set @Cmd = N'' + 'insert into [' + @DestDB  + '].[dbo].[NextYearSalLabels] (' 
                   + 'EmployersID , AuditLogonID, Salary1Label, Salary2Label, Salary3Label, Salary4Label, Salary5Label, Salary6Label, Salary7Label '
                   + ') select '
                   + ltrim(@NewEmployersID) + ' as EmployersID, ' 
                   + ltrim(@AuditLogonID) +  ' as AuditLogonID, ' 
                   + 'Salary1Label, Salary2Label, Salary3Label, Salary4Label, Salary5Label, Salary6Label, Salary7Label '
                   + 'from [' + @SourceDB + '].[dbo].[NextYearSalLabels] where EmployersID=' + ltrim(@SourceID) + ' '

    exec sp_executesql @Cmd

    /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

-- Process EmployerInfoLabel

    /* write the employers Info Label record */
    set @Cmd = N'' + 'insert into [' + @DestDB  + '].[dbo].[EmployerInfoLabel] (  '
                   + 'EmployersID,  AuditLogonID, InfoField1Label, InfoField2Label, InfoField3Label, InfoField4Label, InfoField5Label, InfoField6Label, InfoField7Label, InfoField8Label '
                   + ') select ' 
                   + ltrim(@NewEmployersID) + ' as EmployersID, ' 
                   + ltrim(@AuditLogonID) + ' as AuditLogonID, '
                   + 'InfoField1Label, InfoField2Label, InfoField3Label, InfoField4Label, InfoField5Label, InfoField6Label, InfoField7Label, InfoField8Label '
                   + 'from [' + @SourceDB + '].[dbo].[EmployerInfoLabel] where EmployersID=' + ltrim(@SourceID) + ' '

    exec sp_executesql @Cmd

    /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

-- Process EmployerOrgLabel

    /* write the employers Info Label record */
    set @Cmd = N'' + 'insert into [' + @DestDB  + '].[dbo].[EmployerOrgLabel] ( '
                   + 'EmployersID, '
                   + 'AuditLogonID, '
                   + 'OrgField1Label,OrgField2Label,OrgField3Label,OrgField4Label,OrgField5Label,OrgField6Label,OrgField7Label,OrgField8Label,OrgField9Label '
                   + ') select ' 
                   + ltrim(@NewEmployersID) + ' as EmployersID, ' 
                   + ltrim(@AuditLogonID) + ' as AuditLogonID, '
                   + 'OrgField1Label,OrgField2Label,OrgField3Label,OrgField4Label,OrgField5Label,OrgField6Label,OrgField7Label,OrgField8Label,OrgField9Label '
                   + 'from [' + @SourceDB + '].[dbo].[EmployerOrgLabel] where EmployersID=' + ltrim(@SourceID) + ' ' 

    exec sp_executesql @Cmd

    /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

-- Process EmployerOrgDateLabel

    /* write the employers Ord Date Label record */
    set @Cmd = N'' + 'insert into [' + @DestDB  + '].[dbo].[EmployerOrgDateLabel] ( '
                   + 'EmployersID,AuditLogonID,OrgFieldDate1Label,OrgFieldDate2Label,OrgFieldDate3Label,OrgFieldDate4Label,OrgFieldDate5Label '
                   + ') select '
                   + ltrim(@NewEmployersID) + ' as EmployersID, ' 
                   + ltrim(@AuditLogonID) + ' as AuditLogonID, '
                   + 'OrgFieldDate1Label,OrgFieldDate2Label,OrgFieldDate3Label,OrgFieldDate4Label,OrgFieldDate5Label '
                   + 'from [' + @SourceDB + '].[dbo].[EmployerOrgDateLabel] where EmployersID=' + ltrim(@SourceID) + ' '
  
    exec sp_executesql @Cmd

    /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

-- Process EmployerPersonStatus

    /* write the employers Person Status record */
    /** New fields added to Version 5.0 -- 1/8/2003 Yogesh**/
    /** New fields added to Version 5.0 -- 1/9/2003 Yogesh**/
    set @Cmd = N'' + 'insert into [' + @DestDB  + '].[dbo].[EmployerPersonStatus] ( '
                   + 'EmployersID, AuditLogonID, eePersonStatusID, PersonStatusName,DisableLogonFlag,ManageByAdminFlag,ReceiveEmailFlag,ReceiveDefaultFlag'
                   + ') select '
                   + ltrim(@NewEmployersID) + ' as EmployersID, ' 
                   + ltrim(@AuditLogonID) + ' as AuditLogonID, '
                   + 'eePersonStatusID, PersonStatusName,DisableLogonFlag,ManageByAdminFlag,ReceiveEmailFlag,ReceiveDefaultFlag '
                   + 'from [' + @SourceDB + '].[dbo].[EmployerPersonStatus] where EmployersID=' + ltrim(@SourceID) + ' '

  
    exec sp_executesql @Cmd

    /* Check for an error */
    select @Error = @@ERROR
    if ( @Error<>0 )
    begin
        select @Status=10
        goto error_handler
    end

-- Process EmployersZipCodes
    set @Cmd = N'' + 'insert into [' + @DestDB  + '].[dbo].[EmployersZipCodes] (EmployersID, EmployersZipCodes, AuditLogonID) '
                   + 'select ' + ltrim(@NewEmployersID) + ' as EmployersID, EmployersZipCodes, ' + ltrim(@AuditLogonID) + ' as AuditLogonID '
                   + 'from [' + @SourceDB  + '].[dbo].[EmployersZipCodes] '
                   + 'where EmployersID = ' + ltrim(@SourceID) + ' '


      exec sp_executesql @Cmd

      /* Check for an error */
      select @Error = @@ERROR
      if ( @Error<>0 )
      begin
          select @Status=10
          goto error_handler
      end

-- Process EmployersCostFieldConfig

    set @Cmd = N'' + 'insert into [' + @DestDB  + '].[dbo].[EmployersCostFieldConfig] ( EmployersID, eeCostFieldID, CalculateCostFlag, CalculateVolumeFlag, AuditLogonID ) '
                   + 'select ' + ltrim(@NewEmployersID) + ' as EmployersID, eeCostFieldID, CalculateCostFlag, CalculateVolumeFlag, ' + ltrim(@AuditLogonID) + ' as AuditLogonID '
                   + 'from [' + @SourceDB  + '].[dbo].[EmployersCostFieldConfig] '
                   + 'where EmployersID = ' + ltrim(@SourceID) + ' '
                   + 'and eeCostFieldID in (select eeCostFieldID from [' + @DestDB  + '].[dbo].[eeCostField]) '

      exec sp_executesql @Cmd

      /* Check for an error */
      select @Error = @@ERROR
      if ( @Error<>0 )
      begin
          select @Status=10
          goto error_handler
      end
		
    /* completed ok */ 

    exec cfg_Copy_LogHeader 0,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @NewEmployersID, @MyName, 0, 0, @AuditLogonID, @Jobnumber output

    insert into dbo.CNF_CopyAdditionalInfo (JobID, CNFTableKeysID, SourceID, DestinationID) values (@Jobnumber, 7, @SourceID, @NewEmployersID)

    if @StartTrans = 0
        commit transaction @MyName

    if @Message is not null
        set @Message = @Message + ' ' + char(13)
    else 
        set @Message = ''

    set @Message= '' + @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 0)

    set @RetVal=0

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber
return 

error_handler:

    if CURSOR_STATUS('global', 'sumCursor') <> -3
       deallocate sumCursor

    if @StartTrans = 0
        rollback transaction @MyName

    if @Status <> 0 
       begin     
            /* A status of 10 means SQL server reported an error.  Fetch the error description from the sysmessages table. */
            if @Status=10
               begin

                  /* SQL Server internal (system) errOR : */
                  exec dbo.cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @NewEmployersID, @MyName , 1000, @Error, @AuditLogonID, @Jobnumber output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  select @Message = @Message + (select CNFMessage from CNF_CopyMessages_Sys where CNFMessageType=1 AND CNFMessageNumber = 1000)

               end
            else 
               begin    
               /* business rule or logic violation : */ 

                  exec cfg_Copy_LogHeader 1,@MyName, @SourceSvrID, @DestSvrID, @SourceID, @NewEmployersID, @MyName , @MessageNum, 0, @AuditLogonID, @Jobnumber output
                  if @Message is not null
                     set @Message = @Message + ' ' + char(13)
                  else 
                     set @Message = ''

                  select @Message = @Message + (select CNFMessage from CNF_CopyMessages_SYS where CNFMessageType=1 AND CNFMessageNumber = @MessageNum)
               end
          end 
 

     set @RetVal=1

    if @StartTrans = 0
        exec dbo.cfg_Copy_GetLoggedInfo @Jobnumber=@Jobnumber

return 
GO
 
