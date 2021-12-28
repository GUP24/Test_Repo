SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON
GO

CREATE Procedure stage.stp_I_Employers
	@EmployersID int = Null,
	@Name varchar(50),
	@FEDID int ,
	@SignatureTypeFlag tinyint = 0,
	@CurrentBenefitShowFlag tinyint = 0,
	@EmployerURL varchar(100) = Null,
	@CurrentBenefitFlag tinyint = 0,
	@AutomaticDependentCovFlag tinyint = 0,
	@BeneficiaryShowFlag tinyint = 0,
	@DependentShowFlag tinyint = 0,
	@EncryptPasswordFlag tinyint = 0,
	@DomesticPartnerFlag tinyint = 0,
	@AddressChangeFlag tinyint = 3,
	@AuditLogonID int,
	@UniqueKey varchar(50)= Null,
	@ShowPremiumCostFlag tinyint = 0,
	@ReInstatementMaxDays int,
	@NotReInstatementMaxDays int,
	@CNFContactFirstName varchar(50) = NULL,
	@CNFContactMiddleName varchar(50) = NULL,
	@CNFContactLastName varchar(50) = NULL,
	@CNFContactPhone varchar(50) = NULL,
	@CNFContactEmail varchar(50) = NULL,
	@CNFServerInfoID int,
	@HomePageMessage varchar(500) = NULL,
	@HomePageColor varchar(50) = NULL,
	@LogonSecurityFlag tinyint = 0,
	@UserIDPWDChangeFlag tinyint = 0,
	@ForcedSeqStepFlag tinyint = 0,
	@AdditionalDependentDataFlag tinyint = 0,
	@GroupEmployerID int = NULL,
	@FromEmailName varchar(50) = NULL,
	@FromEmailID varchar(50) = NULL,
	@SICCode varchar(4) = NULL,
	@BenefitBankType varchar(10) = NULL,
	@BenefitBankDescription varchar(40) = NULL,
	@CensusLoadUserFlag tinyint = 0,
	@DefaultUserPwdFlag tinyint = 0,
	@GroupEmployerTypeFlag tinyint = 0,
	@TemplateFlag tinyint = 0,
	@CYBenefitSummaryTemplate int = 0,
	@NYBenefitSummaryTemplate int = 0,
	@SalaryIllustrationFlag tinyint = 0,
	@AddlDepCustodialDataFlag tinyint = 0,
	@AddlDepEmpInfoDataFlag tinyint  = 0,
	@AddlDepHealthDataFlag tinyint = 0,
	@AddlDepMailDataFlag tinyint  = 0,
	@AddlDepSchoolDataFlag tinyint  = 0,
	@TaxStatusFlag tinyint = 0,
	@FlexCreditUsageFlag tinyint = 0,
	@FlexCreditName varchar(50) = null,
	@FlexUpdateFlag tinyint = 0,
	@EarnedCreditsDisplayFlag tinyint = 0,
	@AllocatedCreditsDisplayFlag tinyint = 0,
	@RemainingCreditsDisplayFlag tinyint = 0,
	@ExcessCreditsFlag tinyint  = 0,
	@CYtoNYBenefitFlag tinyint = 0,
	@FlexSysProcessFlag tinyint = 0,
	@ShowCurrentBenefitOnAEFlag tinyint = 0,
	@SignOnType tinyint = 0,
	@BICType tinyint = 0,
	@BICURL varchar(500) = NULL,
	@EditQLEEffectiveDate tinyint = 0,
	@ClientPremiumFlag tinyint = 0,
	@AllowDependentVerificationFlag tinyint = 0,
	@FutureEventsFlag tinyint = 0,
	@ShowEmployeeID tinyint = 0,
	@DependentSSNFlag tinyint = 0

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 03/04/2002
	Created By			: Yogesh P
	Description			: This Procedure Inserts a New Client in the Configure and Campus Database. It is based on a Single Transaction. It also inserts the mandatory information
					in the DynamicColumns , EmployersFeatures,EmployersEvents and EmployersCustomizeMessage

	Modification Date	: 6/26/2002
	Modified By			: Yogesh P
	Description			: This procedure has been modified for 4.5 compliance. Also an additional scenario of inserting data in the EmployerPersonStatus is present. It inserts only System
									defined PersonStatus. In case the GroupEmployerTypeFlag is set to zero then a new Group is first created and then the process of Client creation starts.

	Modification Date	: 1/8/2003
	Modified By			: Yogesh P
	Description			: 		This procedure has been changed for version 5.0 complaince. New columns added to the table

	Modification Date	: 3/6/2003
	Modified By			: Yogesh P
	Description			: added TaxStatusFlag to the Insert and parameters. changed the PersonStatus insert statement to handle the
	flag setting in case of Active Person Status being inserted. For Active All flags  = 1 For Termination All Flag = 0

	Modification Date	: 3/13/2003
	Modified By			: Yogesh P
	Description			: Only Messages with FeatureID = 0 and ProductTypeID = 0 will be inserted during new client creation

	Modification Date	: 3/1/2004
	Modified By			: Yogesh P
	Description			: added new fields as a part of 5.5 release

	Modification Date	: 3/16/2004
	Modified By			: Subhash
	Description			: Added changes for new filed "ShowCurrentBenefitOnAEFlag" to employers table

	Modification Date	: 10/15/2004
	Modified By			: scudd
	Description			: Add SignOnType, BICType, BICURL for Campus 6.0 Release

	Modification Date	: 1/31/2005
	Modified By			: Carlis
	Description			: Add EditQLEEffectiveDate and ClientPremiumFlag for Campus 6.5 Release

	Modification Date	: 4/13/2007
	Modified By			: Subhash
	Description			: TD#6941 Email Spoofing not allowed.

	Modification Date	: 1/16/2008
	Modified By			: Carlis
	Description			: Add AllowDependentVerificationFlag

	Modification Date	: 1/25/2008
	Modified By			: Subhash
	Description			: Add FutureEventsFlag

	Modification Date	: 8/5/2008
	Modified By			: Subhash
	Description			: Added ShowEmployeeID field

	Modification Date	: 1/14/2009
	Modified By			: Subhash
	Description			: Added DependentSSNFlag field
**/

/** Test Variable Definition
DECLARE	@EmployersID int
DECLARE	@Name varchar(50)
DECLARE	@FEDID int
	--@CurrentYearPlanStartDate smalldatetime,
--	@NextYearPlanStartDate smalldatetime,
DECLARE	@SignatureTypeFlag tinyint
DECLARE	@CurrentBenefitShowFlag tinyint
DECLARE	@EmployerURL varchar(100)
DECLARE	@CurrentBenefitFlag tinyint
DECLARE	@AutomaticDependentCovFlag tinyint
DECLARE	@BeneficiaryShowFlag tinyint
DECLARE	@DependentShowFlag tinyint
DECLARE	@EncryptPasswordFlag tinyint
DECLARE	@DomesticPartnerFlag tinyint
DECLARE	@AddressChangeFlag tinyint
DECLARE	@AuditLogonID int
DECLARE	@UniqueKey varchar(50)
DECLARE	@ShowPremiumCostFlag tinyint
DECLARE	@ReInstatementMaxDays int
DECLARE	@NotReInstatementMaxDays int
DECLARE	@CNFContactFirstName varchar(50)
DECLARE	@CNFContactMiddleName varchar(50)
DECLARE	@CNFContactLastName varchar(50)
DECLARE	@CNFContactPhone varchar(50)
DECLARE	@CNFContactEmail varchar(50)
DECLARE	@CNFServerInfoID int
DECLARE	@HomePageMessage varchar(500)
DECLARE	@HomePageColor varchar(50)
DECLARE	@LogonSecurityFlag tinyint
DECLARE	@UserIDPWDChangeFlag tinyint
DECLARE	@ForcedSeqStepFlag tinyint
DECLARE	@AdditionalDependentDataFlag tinyint
DECLARE	@GroupEmployerID int
DECLARE	@FromEmailName varchar(50)
DECLARE	@FromEmailID varchar(50)
DECLARE	@SICCode varchar(4)
DECLARE	@BenefitBankType varchar(10)
DECLARE	@BenefitBankDescription varchar(40)
DECLARE	@CensusLoadUserFlag tinyint
DECLARE	@DefaultUserPwdFlag tinyint
DECLARE	@GroupEmployerTypeFlag tinyint
DECLARE	@AdminEmailID varchar(50)
DECLARE	@AdminEmailName varchar(50)
DECLARE	@TemplateFlag tinyint
DECLARE	@CYBenefitSummaryTemplate int
DECLARE	@NYBenefitSummaryTemplate int
DECLARE	@SalaryIllustrationFlag tinyint
DECLARE	@ReturnCode int
DECLARE	 @NewID int
--Set @EmployersID = 17
Set @Name = "Con1figure Company Ltd"
Set @FEDID = 59390113
--Set @CurrentYearPlanStartDate = '1/1/2001'
--Set @NextYearPlanStartDate = '1/1/2002'
Set @AuditLogonID = 3
--Set @DomesticPartnerFlag = 1
--Set @CurrentBenefitFlag = 1
--Set @DependentShowFlag = 1
--Set @BeneficiaryShowFlag = 1
Set @UniqueKey = "2CNFGUNQ"
--Set @ReInstatementMaxDays = 30
--Set @NotReInstatementMaxDays = 365
Set @CNFServerInfoID = 1
--Set @TemplateFlag = 0
--Set @GroupEmployerID = 4
Set @GroupEmployerTypeFlag = 0
End Test Variable Definition **/
/** Code Definitions
ReturnCode : 0 --Success with UniqueKey , 1--Failure,3--Success without UniqueKey
End of Code Definitions **/

Declare @CampDBName varchar(50),@cmd varchar(5000), @Str1 varchar(50), @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100), @MaxCampusEmployersID int , @MaxConfigEmployersID int
Declare @NewEmployersID int, @UniqueKeyCount int, @CNFSetupStartDate smalldatetime
Declare @CNFConfigStatusID int, @NewClientID int
Declare @eeStartHereMessageID int, @DefaultMessage varchar(700)
Declare @GEStatus int,@PersonStatusCount int
Declare @ErrorList varchar(50)
Declare @TransactionName varchar(50)

Set @Str1 = 'Null'
Set @ErrorList = ' '
Set @TransactionName  = object_name(@@ProcID)
Set @FromEmailID = 'EnrollmentSupport@enrollment.com' --TD#6941

BEGIN
	SET NOCOUNT ON
	SET TRANSACTION ISOLATION LEVEL SERIALIZABLE
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName  @CNFServerInfoID, @CampDBName output

	if @BICType = 1
		Set @BICURL = Null
		
	Set @cmd1 = N''+'Select @NewEmployersID =  isnull(max(EmployersID),0) + 1  from '+ltrim(@CampDBName)+'.dbo.Employers'
	Set @paramdef = N' @NewEmployersID int Output'
	Exec sp_executesql @cmd1,@paramdef,@NewEmployersID Output

	Set @cmd1 = ""
	Set @paramdef = ""

	Select @NewClientID = isnull(max(CNFClientID),0) + 1 from CNF_ClientSetupInfo
	Set @CNFSetupStartDate = getdate()
	Select @CNFConfigStatusID = CNFConfigStatusID from CNF_ConfigStatus_SYS Where CNFDefaultFlag = 1

	/** Checks whether the UniqueKey si unique in the DB**/
	If Not (@UniqueKey is Null)
		BEGIN
			Set @cmd1 = N''+'Select @UniqueKeyCount  =  count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where UniqueKey = "'+ltrim(@UniqueKey)+'"'+''
			Set @paramdef = N' @UniqueKeyCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @UniqueKeyCount Output
			Set @cmd1 = ""
			Set @paramdef = ""
			If @UniqueKeyCount !=  0
				Set @ErrorList = '(10003'
		END
	Else
		Set @UniqueKeyCount = 0

	Set @cmd1 = N''+' Select @UniqueKeyCount = count(*)  from '+ltrim(@CampDBName)+'.dbo.Employers Where Name = "'+ltrim(@Name)+'"'
	Set @paramdef = N' @UniqueKeyCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@UniqueKeyCount Output
	If @UniqueKeyCount != 0
		BEGIN
			If len(@ErrorList) = 0
				Set @ErrorList = '(10001'
			Else
				Set @ErrorList = @ErrorList  + ',10001'
		END


	Set @cmd1 = N''+' Select @UniqueKeyCount = count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where FEDID = '+ltrim(@FEDID)
	Set @paramdef = N' @UniqueKeyCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@UniqueKeyCount Output

	If @UniqueKeyCount != 0
		BEGIN
			If len(@ErrorList) = 0
				Set @ErrorList = '(10002'
			Else
				Set @ErrorList = @ErrorList  + ',10002'
		END


If len(@ErrorList) > 0
	BEGIN
		Set @ErrorList = @ErrorList + ')'
		GOTO ReturnResult
	END

--	Select @NewClientID
--	Select @NewEmployersID
--	Select @UniqueKeyCount
--	Select @GroupEmployerID
	If @UniqueKeyCount = 0
		BEGIN
			BEGIN TRANSACTION @TransactionName
			/** Create GroupEmployer incase the GroupEmployerTypeFlag is zero **/
			If @GroupEmployerID = 0 OR @GroupEmployerID is NULL
				BEGIN
					Exec stp_I_GroupEmployer NULL,@Name,0,1,NULL,@AuditLogonID,@CNFServerInfoID,NULL,NULL,@GEStatus Output, @GroupEmployerID Output
					Set @GroupEmployerTypeFlag = 0
					If  @GroupEmployerID <= 0 OR @GroupEmployerID is NULL
						BEGIN
							Set @ErrorList = '(10004)'
							GOTO RollBackTransaction
						END
				END
			Else
				BEGIN
					Set @GroupEmployerTypeFlag = 1
					-- This code is added to ensure that if there is only only client with GroupEmployerTypeFlag  = 0 and then same group is now being assigned to
					-- some other client then the first client's GroupEmployerTypeFlag should be updated to 1 as it is no longer only one company in that group -- 8/28/2002-- Yogesh
					-- Change Request By : Raymond
						Exec stp_M_GroupEmployerStatus @EmployersID,@GroupEmployerID,0,@CNFServerInfoID
				END
				/** The Config Status of the New client will always be set to 1 **/
				Set @cmd = 'Insert into CNF_ClientSetupInfo
					(CNFClientID,CNFClientName,CNFSetupStartDate,CNFContactFirstName,
					 CNFContactMiddleName,CNFContactLastName,CNFContactPhone,
					 CNFContactEmail,CNFConfigStatusID,AuditLogonID)
					Values('+ltrim(@NewClientID)+',"'+ltrim(@Name)+'","'+ltrim(@CNFSetupStartDate)+'",
					'+isnull('"'+ltrim(@CNFContactFirstName)+'"', @Str1)+','+isnull('"'+ltrim(@CNFContactMiddleName)+'"', @Str1)+',
					'+isnull('"'+ltrim(@CNFContactLastName)+'"', @Str1)+','+isnull('"'+ltrim(@CNFContactPhone)+'"', @Str1)+',
					'+isnull('"'+ltrim(@CNFContactEmail)+'"', @Str1)+',1,'+ltrim(@AuditLogonID)+')'
				Exec (@cmd)
				If @@Error != 0 OR @@RowCount <= 0
					GOTO RollBackTransaction
				If (@cmd is NULL) OR (@CMD = "")
					GOTO RollbackTransaction

				Set @cmd = ""
				/** 3/6/2003 START**/
--				Select 'STEP 1 COMPLETE'
				Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.Employers
					(EmployersID, Name,FEDID,EmployerURL,CurrentBenefitFlag,BeneficiaryShowFlag,
					DependentShowFlag,EncryptPasswordFlag,DomesticPartnerFlag,AddressChangeFlag,
					UniqueKey,ShowPremiumCostFlag,ReInstatementMaxDays,NotReInstatementMaxDays,
					HomePageMessage,HomePageColor,LogonSecurityFlag,
					AutomaticDependentCovFlag,UserIDPWDChangeFlag,ForcedSeqStepFlag,AddlDependentDataFlag,
					GroupEmployerID,FromEmailName,FromEmailID,SICCode,BenefitBankType,BenefitBankDescription,CensusLoadUserFlag,
					DefaultUserPwdFlag,GroupEmployerTypeFlag,
					CYBenefitSummaryTemplate,NYBenefitSummaryTemplate,SalaryIllustrationFlag,
					SignatureTypeFlag,CurrentBenefitShowFlag,TemplateFlag,
					AddlDepCustodialDataFlag,AddlDepEmpInfoDataFlag,AddlDepHealthDataFlag,AddlDepMailDataFlag,AddlDepSchoolDataFlag,
					TaxStatusFlag,ConfigID,AuditLogonID,FlexCreditUsageFlag,FlexCreditName,FlexUpdateFlag,EarnedCreditsDisplayFlag,
					AllocatedCreditsDisplayFlag,RemainingCreditsDisplayFlag,ExcessCreditsFlag,CYtoNYBenefitFlag,FlexSysProcessFlag,ShowCurrentBenefitOnAEFlag,
					SignOnType, BICType, BICURL, EditQLEEffectiveDate, ClientPremiumFlag, AllowDependentVerificationFlag, FutureEventsFlag, ShowEmployeeID,
					DependentSSNFlag)
					Values	('+ltrim(@NewEmployersID)+',"'+ltrim(@Name)+'",'+ltrim(@FEDID)+','+ISNULL('"'+ltrim(@EmployerURL)+'"',@Str1)+',
					'+ISNULL(ltrim(str(@CurrentBenefitFlag)),0)+','+ISNULL(ltrim(str(@BeneficiaryShowFlag)),0)+',
					'+ISNULL(ltrim(str(@DependentShowFlag)),0)+','+ISNULL(str(ltrim(@EncryptPasswordFlag)),0)+',
					'+ISNULL(str(ltrim(@DomesticPartnerFlag)),0)+','+ISNULL(ltrim(str(@AddressChangeFlag)),3)+',
					'+ISNULL('"'+ltrim(@UniqueKey)+'"', @Str1)+','+ISNULL(ltrim(str(@ShowPremiumCostFlag)),0)+',
					'+ISNULL(ltrim(str(@ReInstatementMaxDays)),0)+','+ISNULL(ltrim(str(@NotReInstatementMaxDays)),0)+',
					'+ISNULL('"'+ltrim(@HomePageMessage)+'"', @Str1)+','+ISNULL('"'+ltrim(@HomePageColor)+'"', @Str1)+',
					'+ISNULL(ltrim(str(@LogonSecurityFlag)),0)+','+ISNULL(ltrim(str(@AutomaticDependentCovFlag)),0)+',
					'+ISNULL(ltrim(str(@UserIDPWDChangeFlag)),0)+','+ISNULL(ltrim(str(@ForcedSeqStepFlag)),0)+',
					'+ISNULL(ltrim(str(@AdditionalDependentDataFlag)),0)+','+ISNULL(ltrim(str(@GroupEmployerID)),0)+',
					'+ISNULL('"'+ltrim(@FromEmailName)+'"', @Str1)+','+ISNULL('"'+ltrim(@FromEmailID)+'"', @Str1)+',
					'+ISNULL('"'+ltrim(@SICCode)+'"', @Str1)+','+ISNULL('"'+ltrim(@BenefitBankType)+'"', @Str1)+',
					'+ISNULL('"'+ltrim(@BenefitBankDescription)+'"', @Str1)+','+ISNULL(ltrim(str(@CensusLoadUserFlag)),0)+',
					'+ISNULL(ltrim(str(@DefaultUserPwdFlag)),0)+','+ISNULL(ltrim(str(@GroupEmployerTypeFlag)),0)+',
					'+ISNULL(ltrim(str(@CYBenefitSummaryTemplate)),0)+','+ISNULL(ltrim(str(@NYBenefitSummaryTemplate)),0)+',
					'+ISNULL(ltrim(str(@SalaryIllustrationFlag)),0)+','+ISNULL(ltrim(str(@SignatureTypeFlag)),0)+',
					'+ISNULL(ltrim(str(@CurrentBenefitShowFlag)),0)+','+isnull(ltrim(str(@TemplateFlag)),0)+',
					'+isnull(ltrim(str(@AddlDepCustodialDataFlag)),0)+','+isnull(ltrim(str(@AddlDepEmpInfoDataFlag)),0)+',
					'+isnull(ltrim(str(@AddlDepHealthDataFlag)),0)+','+isnull(ltrim(str(@AddlDepMailDataFlag)),0)+',
					'+isnull(ltrim(str(@AddlDepSchoolDataFlag)),0)+','+isnull(ltrim(str(@TaxStatusFlag)),0)+','+ltrim(@NewClientID)+','+ltrim(@AuditLogonID)+',
					'+isnull(ltrim(str(@FlexCreditUsageFlag)),0)+','+ISNULL('"'+ltrim(@FlexCreditName)+'"', @Str1)+','+isnull(ltrim(str(@FlexUpdateFlag)),0)+',
					'+isnull(ltrim(str(@EarnedCreditsDisplayFlag)),0)+','+isnull(ltrim(str(@AllocatedCreditsDisplayFlag)),0)+','+isnull(ltrim(str(@RemainingCreditsDisplayFlag)),0)+',
					'+isnull(ltrim(str(@ExcessCreditsFlag)),0)+','+isnull(ltrim(str(@CYtoNYBenefitFlag)),0)+','+isnull(ltrim(str(@FlexSysProcessFlag)),0)+',
					'+isnull(ltrim(str(@ShowCurrentBenefitOnAEFlag)),0)+',
					'+isnull(ltrim(str(@SignOnType)),0)+','+isnull(ltrim(str(@BICType)),0)+',
					'+ISNULL('"'+ltrim(@BICURL)+'"', @Str1)+',
					'+IsNull(ltrim(str(@EditQLEEffectiveDate)),0)+',					
					'+IsNull(ltrim(str(@ClientPremiumFlag)),0)+',
					'+IsNull(ltrim(str(@AllowDependentVerificationFlag)),0)+',
					'+IsNull(ltrim(str(@FutureEventsFlag)),0)+',
					'+IsNull(ltrim(str(@ShowEmployeeID)),0)+','+isnull(ltrim(str(@DependentSSNFlag)),0)+')'
				/** 3/6/2003 END*/
				Exec (@cmd)
				If @@Error != 0 OR @@RowCount <= 0
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction

				Set @cmd = ""

--				Select 'STEP 2 COMPLETE'
				/** This Code Inserts into DynamicColumns Table all the Mandatory Columns **/
				Set @cmd = 'If Exists (Select * from '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns Where RequiredFlag = 1)
				Insert into CNF_DynamicColumns(CNFeeDynamicColumnsID,CNFEmployersID,CNFCaption,CNFColumnOrder,CNFeeTableID,
				CNFValidatedByASP,AuditLogonID) Select eedy.eeDynamicColumnsID,'+ltrim(@NewEmployersID)+',eedy.Name,0,eedy.eeDynamicTablesID,0,
				'+ltrim(@AuditLogonID)+' from '+ltrim(@CampDBName)+'.dbo.eeDynamicColumns eedy Where eedy.RequiredFlag = 1'
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction

				Set @cmd = ""

--				Select 'STEP 3 COMPLETE'
				Set @cmd = ' If Exists (Select * from '+ltrim(@CampDBName)+'.dbo.eeEvents Where MandatoryFlag = 1or EventDefinitionFlag = 4)
				Insert into '+ltrim(@CampDBName)+'.dbo.EmployersEvents(eeEventsID,EmployersID,EmployersEventName,ASPPage,NavigationBarLabel,AuditLogonID)
				Select eeEventsID,'+ltrim(@NewEmployersID)+',EventName,ASPUrlLink,NavigationBarLabel,'+ltrim(@AuditLogonID)+' 	from '+ltrim(@CampDBName)+'.dbo.eeEvents
				Where MandatoryFlag = 1OR EventDefinitionFlag = 4 '
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction

				Set @cmd = ""

--				Select 'STEP 5 COMPLETE'
			/** 3/13/2003 START **/
	/**			Set @cmd = 'If Exists (Select * from '+ltrim(@CampDBName)+'.dbo.eeDefaultMessage Where ProductTypeID = 0 and eeFeaturesID  = 0)
				Insert into '+ltrim(@CampDBName)+'.dbo.EmployersCustomizeMessage(EmployersID,eeASPPageID,eeASPSectionID,eeASPSectionName,eeFeaturesID,
				BenDepFlag,CurrentAEFlag,PersonsAdminFlag,ProductsID,Message,AuditLogonID)	Select '+ltrim(@NewEmployersID)+',eeASPPageID,eeASPSectionID,
				eeASPSectionName,eeFeaturesID,BenDepFlag,CurrentAEFlag,PersonsAdminFlag,0,Message,'+ltrim(@AuditLogonID)+' from
				'+ltrim(@CampDBName)+'.dbo.eeDefaultMessage Where ProductTypeID = 0 and eeFeaturesID = 0'
			**/	
			/** 3/13/2003 END **/
			--	Exec (@cmd)
			--	If @@Error != 0
			--		GOTO RollbackTransaction
			--	If (@cmd is Null) OR (@cmd = "")
			--		GOTO RollbackTransaction

				Set @cmd = ""
--				Select 'STEP 6 COMPLETE'
				Set @cmd = 'Declare Csr_StartHereMessage Cursor For Select eeStartHereMessageID,DefaultMessage from '+ltrim(@CampDBName)+'.dbo.eeStartHereMessage'
				Exec (@cmd)
				Open Csr_StartHereMessage
				Fetch Next from Csr_StartHereMessage into @eeStartHereMessageID,@DefaultMessage

				Set @cmd= ""

				While @@Fetch_Status = 0
					BEGIN
						Set @cmd = 'Insert into '+ltrim(@CampDBName)+'.dbo.StartHereCustomizeMessage
							(CustomizeMessageID,eeStartHereMessageID,EmployersID,CustomizeMessage,AuditLogonID)
							Select isnull(max(CustomizeMessageID),0) + 1,'+ltrim(@eeStartHereMessageID)+',
							'+ltrim(@NewEmployersID)+',"'+ltrim(@DefaultMessage)+'",'+ltrim(@AuditLogonID)+'
							from '+ltrim(@CampDBName)+'.dbo.StartHereCustomizeMessage '
--						Print (@cmd)
						Exec (@cmd)
						If @@Error != 0 OR @@RowCount <= 0
							GOTO RollbackTransaction
						If (@cmd is Null) OR (@cmd = "")
							GOTO RollbackTransaction

						Set @cmd = ""
						Fetch Next from Csr_StartHereMessage into @eeStartHereMessageID,@DefaultMessage
					END
				Close Csr_StartHereMessage
				Deallocate Csr_StartHereMessage

				/** 3/6/2003 START **/
--				STEP 7 COMPLETE
				Set @cmd = 'If Exists (Select * from '+ltrim(@CampDBName)+'.dbo.eePersonStatus Where PersonStatusTypeFlag = 0)
				Insert into '+ltrim(@CampDBName)+'.dbo.EmployerPersonStatus(eePersonStatusID,EmployersID,PersonStatusName,DisableLogonFlag,
				ManageByAdminFlag,ReceiveEmailFlag,ReceiveDefaultFlag,AuditLogonID)
				Select eePersonStatusID,'+ltrim(@NewEmployersID)+',Description,
				Case eePersonStatusID When 14 Then 1 Else 0 End as DisableLogonFlag,
				Case eePersonStatusID When 14 Then 1 Else 0 End as ManageByAdminFlag,
				Case eePersonStatusID When 14 Then 1 Else 0 End as ReceiveEmailFlag,
				Case eePersonStatusID When 14 Then 1 Else 0 End as ReceiveDefaultFlag,
				'+ltrim(@AuditLogonID)+' 	from '+ltrim(@CampDBName)+'.dbo.eePersonStatus
				Where PersonStatusTypeFlag = 0'
				/** 3/6/2003 END**/
				Exec (@cmd)
				If @@Error != 0
					GOTO RollbackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction

				Goto CommitandComplete
		END
	Else
		BEGIN
			Set @ErrorList = '(10005)'
			GOTO RollBackTransaction
		END

RollBackTransaction:
	If Cursor_Status('global','Csr_StartHereMessage') <> -3
		Deallocate Csr_StartHereMessage
	If @@Trancount > 0
	/** The Transaction Name was incorrect and hence in case of a rollback there could be problems **/
		ROLLBACK TRANSACTION @TransactionName
	If Len(@ErrorList) = 0
		Set @ErrorList = '(10005)'
	GOTO ReturnResult
CommitandComplete:
	If @@Trancount  > 0
		COMMIT TRANSACTION @TransactionName
	Set @ErrorList = '(0)'
ReturnResult:
Set XACT_ABORT OFF
If len(ltrim(@ErrorList))= 0
	Set @cmd = 'Select CNFMessageNumber,CNFMessage from CNF_CopyMessages_SYS Where CNFMessageNumber = -1'
Else
	BEGIN
		If @ErrorList = '(0)'
			Set @cmd = 'Select CNFMessageNumber = 0,CNFMessage = '+ltrim(@NewEmployersID)
		Else
			Set @cmd = 'Select CNFMessageNumber,CNFMessage from CNF_CopyMessages_SYS Where CNFMessageNumber in '+ltrim(@ErrorList)
	END
Exec (@cmd)
--Select @ReturnCode
 --Select @NewID
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON
GO


