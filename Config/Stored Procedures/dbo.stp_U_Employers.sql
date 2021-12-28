SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON
GO
/****** Object:  Stored Procedure dbo.stp_U_Employers    Script Date: 05/01/2002 3:09:17 PM ******/
CREATE Procedure stage.stp_U_Employers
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
	Description			: This Procedure updates an existing Client in the Configure and Campus Database. It is based on a Single Transaction

	Modification Date		: 1/8/2003
	Modified By			: Yogesh P
	Description			:This procedure has been changed for version 5.0 complaince. New columns added to the table

	Modification Date		: 3/1/2004
	Modified By			: yogesh
	Description			: added 5.5 related changes.

	Modification Date		: 3/16/2004
	Modified By			: Subhash
	Description			: Added changes for new filed "ShowCurrentBenefitOnAEFlag" to employers table

	Modification Date		: 1/31/2005
	Modified By			: Carlis
	Description			:This procedure has been changed for version 6.5 complaince. New columns added to the table

	Modification Date		: 4/13/2007
	Modified By			: Subhash
	Description			: TD#6941 Email Spoofing not allowed.

	Modification Date		: 1/16/2008
	Modified By			: Carlis
	Description			:Added AllowDependentVerificationFlag

	Modification Date		: 1/25/2008
	Modified By			: Subhash
	Description			:Added FutureEventsFlag

	Modification Date		: 8/05/2008
	Modified By			: Subhash
	Description			:Added ShowEmployeeID field

	Modification Date		: 1/14/2009
	Modified By			: Subhash
	Description			:Added DependentSSNFlag field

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

Set @EmployersID = 17
Set @Name = "Configure Client Release 4.5"
Set @FEDID = 8969787
--Set @CurrentYearPlanStartDate = '1/1/2001'
--Set @NextYearPlanStartDate = '1/1/2002'
Set @AuditLogonID = 3
--Set @DomesticPartnerFlag = 1
--Set @CurrentBenefitFlag = 1
--Set @DependentShowFlag = 1
--Set @BeneficiaryShowFlag = 1
Set @UniqueKey = "CNFGRLS"
Set @ReInstatementMaxDays = 30
Set @NotReInstatementMaxDays = 365
Set @CNFServerInfoID = 1
Set @TemplateFlag = 0
Set @GroupEmployerID = 4
Set @GroupEmployerTypeFlag = 1
End Test Variable Definition **/


/** Code Definitions
ReturnCode : 0 -- Success with UniqueKey, 1-- Failure, 3 -- Success without UniqueKey
ProcessFlag : 0 --Update with UniqueKey, 1-- Update without UniqueKey
End of Code Definitions**/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Error int
Declare @RowCount int
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(1000)
Declare @paramdef nvarchar(300)
Declare @UniqueKeyCount int
Declare @KeyEmployersID int
Declare @ProcessFlag int
Declare @PreviousGEFlag tinyint, @PreviousGEID int,@EChangeCode int, @PreviousDomesticPartnerFlag int , @DPFReturnCode int
Declare @PreviousDefaultUserPwdFlag tinyint
Declare @PreviousName varchar(50)
Declare @PreGroupCount int
Declare @PostGroupCount int
Declare @ErrorList varchar(50)
Declare @PreBenShowFlag tinyint,@PreDepShowFlag tinyint
Declare @TransactionName varchar(50)
Declare @GEReturnCode int

Set @Str1 = 'Null'
Set @ErrorList = ' '
Set @TransactionName  = object_name(@@ProcID)
Set @FromEmailID = 'EnrollmentSupport@enrollment.com' --TD#6941

BEGIN
	SET NOCOUNT ON
	SET XACT_ABORT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	if @BICType = 1
		Set @BICURL = Null

	/** UniqueKey validation Check**/
	If Not (@UniqueKey is Null)
		BEGIN
			Set @cmd1 = N''+'Select @UniqueKeyCount  =  count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where UniqueKey = "'+ltrim(@UniqueKey)+'"'+'and EmployersID != '+ltrim(@EmployersID)
			Set @paramdef = N' @UniqueKeyCount int Output '
			Exec sp_executesql @cmd1, @paramdef, @UniqueKeyCount Output
			Set @cmd1 = ""
			Set @paramdef = ""
			If @UniqueKeyCount !=  0
				Set @ErrorList = '(10003'
		END

	/** Unique Name Validation **/
	Set @cmd1 = N''+' Select @UniqueKeyCount = count(*)  from '+ltrim(@CampDBName)+'.dbo.Employers Where Name = "'+ltrim(@Name)+'" and EmployersID != '+ltrim(@EmployersID)
	Set @paramdef = N' @UniqueKeyCount int Output '
	Exec sp_executesql @cmd1,@paramdef,@UniqueKeyCount Output
	If @UniqueKeyCount != 0
		BEGIN
			If len(@ErrorList) = 0
				Set @ErrorList = '(10001'
			Else
				Set @ErrorList = @ErrorList  + ',10001'
		END

	/* Unique FEDID Validation*/
	Set @cmd1 = N''+' Select @UniqueKeyCount = count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where FEDID = '+ltrim(@FEDID)+' and EmployersID != '+ltrim(@EmployersID)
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

	/** Code to process the GroupEmployer and DomesticPartnerFlag concept for the Employer **/
	Set @cmd1 = N''+' Select @PreviousName = Name, @PreviousGEFlag =  GroupEmployerTypeFlag, @PreviousGEID = GroupEmployerID,@PreviousDomesticPartnerFlag = DomesticPartnerFlag,@PreviousDefaultUserPwdFlag = DefaultUserPwdFlag,
		@PreBenShowFlag = BeneficiaryShowFlag,@PreDepShowFlag = DependentShowFlag
		from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)
	Set @paramdef = N' @PreviousName varchar(50) Output, @PreviousGEFlag tinyint Output, @PreviousGEID int Output,@PreviousDomesticPartnerFlag int Output,@PreviousDefaultUserPwdFlag  int Output, @PreBenShowFlag tinyint Output, @PreDepShowFlag tinyint Output '
	Exec sp_executesql @cmd1, @paramdef, @PreviousName Output,@PreviousGEFlag Output,@PreviousGEID Output,@PreviousDomesticPartnerFlag Output,@PreviousDefaultUserPwdFlag Output,@PreBenShowFlag Output,@PreDepShowFlag Output

	Set @cmd1 = ""
	Set @paramdef = ""

--	SELECT 'Previous GE', @PreviousGEFlag
		BEGIN TRANSACTION @TransactionName
		/*Group Changes for an Employer*/
		If @GroupEmployerID = 0 and @PreviousGEFlag = 1 -- If Previous was other and now it is self -- 8 to 0
			BEGIN
				Exec stp_I_GroupEmployer NULL,@Name,0,1,NULL,@AuditLogonID,@CNFServerInfoID,NULL,NULL,@GEReturnCode Output, @GroupEmployerID Output
				If @GEReturnCode <> 0
					GOTO RollbackTransaction
				Set @GroupEmployerTypeFlag  = 0
			END
		Else If @GroupEmployerID >  0 and @PreviousGEFlag = 0  -- If Previous was Self and Now it is Other 0 to 8
			BEGIN
--						Exec stp_D_GroupEmployer @PreviousGEID,@CNFServerInfoID ,@GEReturnCode Output
					Set @GroupEmployerTypeFlag = 1
			END
		Else If @GroupEmployerID = 0 and @PreviousGEFlag = 0 --- 0 to 0
			BEGIN
				Set @GroupEmployerTypeFlag  = 0
				Set @GroupEmployerID = @PreviousGEID
			END
		Else If @GroupEmployerID > 0 and @PreviousGEFlag = 1 -- 8 to 8
			Set @GroupEmployerTypeFlag = 1

		If @PreviousDomesticPartnerFlag IN (1,2) and  @DomesticPartnerFlag = 0
			BEGIN
				Exec stp_D_DomesticPartnerInfo @EmployersID,@PreviousDomesticPartnerFlag,@DomesticPartnerFlag,@CNFServerInfoID,@DPFReturnCode Output
				If @DPFReturnCode > 0
					GOTO RollbackTransaction
			END

		Set @cmd1 = N''+' Select @PreGroupCount  = count(*) from '+ltrim(@CampDBName)+'.dbo.Employers Where GroupEmployerID = '+ltrim(@PreviousGEID)+''
		Set @paramdef = N''+' @PreGroupCount int Output '
		Exec sp_executesql @cmd1,@paramdef,@PreGroupCount Output

		If (@GroupEmployerID is NOT NULL OR @GroupEmployerID != 0)
			BEGIN
				Set @cmd =""

				Set @cmd = 'Update CNF_ClientSetupInfo Set 	CNFClientName = "'+ltrim(@Name)+'",CNFContactFirstName = '+isnull('"'+ltrim(@CNFContactFirstName)+'"',@Str1)+',
				CNFContactMiddleName = '+isnull('"'+ltrim(@CNFContactMiddleName)+'"',@Str1)+',	CNFContactLastName = '+isnull('"'+ltrim(@CNFContactLastName)+'"',@Str1)+',
				CNFContactPhone = '+isnull('"'+ltrim(@CNFContactPhone)+'"',@Str1)+',CNFContactEmail = '+isnull('"'+ltrim(@CNFContactEmail)+'"',@Str1)+',
				AuditLogonID = '+ltrim(@AuditLogonID)+' 	Where CNFClientID = (Select ConfigID from '+ltrim(@CampDBName)+'.dbo.Employers Where  EmployersID = '+ltrim(@EmployersID)+')'
--			print @cmd
				Exec (@cmd)
				If @@Error != 0  OR @@RowCount <= 0
					GOTO RollbackTransaction
				If (@cmd is NULL) OR (@cmd = "")
					GOTO RollbackTransaction

				Set @cmd = ""
	--		Select 'Got Here'
				Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.Employers
				Set	Name = "'+ltrim(@Name)+'",FEDID = '+ltrim(@FEDID)+',EmployerURL = '+ISNULL('"'+ltrim(@EmployerURL)+'"',@Str1)+',
				CurrentBenefitFlag = '+ISNULL(ltrim(str(@CurrentBenefitFlag)),0)+',BeneficiaryShowFlag = '+ISNULL(ltrim(str(@BeneficiaryShowFlag)),0)+',
				DependentShowFlag = '+ISNULL(ltrim(str(@DependentShowFlag)),0)+',EncryptPasswordFlag = '+ISNULL(ltrim(str(@EncryptPasswordFlag)),0)+',
				DomesticPartnerFlag = '+ISNULL(ltrim(str(@DomesticPartnerFlag)),0)+',AddressChangeFlag = '+ISNULL(ltrim(str(@AddressChangeFlag)),3)+',
				UniqueKey = '+isnull('"'+ltrim(@UniqueKey)+'"',@Str1)+',ShowPremiumCostFlag = '+ISNULL(ltrim(str(@ShowPremiumcOSTFlag)),0)+',
				ReInstatementMaxDays = '+ISNULL(ltrim(str(@ReInstatementMaxDays)),0)+',NotReInstatementMaxDays = '+ISNULL(ltrim(str(@NotReInstatementMaxDays)),0)+',
				HomePageMessage = '+ISNULL('"'+ltrim(@HomePageMessage)+'"', @Str1)+',HomePageColor = '+ISNULL('"'+ltrim(@HomePageColor)+'"', @Str1)+',
				LogonSecurityFlag = '+ISNULL(ltrim(str(@LogonSecurityFlag)),0)+',AutomaticDependentCovFlag = '+ISNULL(ltrim(str(@AutomaticDependentCovFlag)),0)+',
				UserIDPWDChangeFlag = '+ISNULL(ltrim(str(@UserIDPWDChangeFlag)),0)+',ForcedSeqStepFlag = '+ISNULL(ltrim(str(@ForcedSeqStepFlag)),0)+',
				AddlDependentDataFlag = '+ISNULL(ltrim(str(@AdditionalDependentDataFlag)),0)+',GroupEmployerID = '+ISNULL(ltrim(str(@GroupEmployerID)),0)+',
				FromEmailName = '+ISNULL('"'+ltrim(@FromEmailName)+'"', @Str1)+',FromEmailID = '+ISNULL('"'+ltrim(@FromEmailID)+'"', @Str1)+',
				SICCode = '+ISNULL('"'+ltrim(@SICCode)+'"', @Str1)+',BenefitBankType = '+ISNULL('"'+ltrim(@BenefitBankType)+'"', @Str1)+',
				BenefitBankDescription = '+ISNULL('"'+ltrim(@BenefitBankDescription)+'"', @Str1)+',CensusLoadUserFlag = '+ISNULL(ltrim(str(@CensusLoadUserFlag)),0)+',
				DefaultUserPwdFlag = '+ISNULL(ltrim(str(@DefaultUserPwdFlag)),0)+',TemplateFlag = '+ISNULL(ltrim(str(@TemplateFlag)),0)+',
				GroupEmployerTypeFlag = '+ISNULL(ltrim(str(@GroupEmployerTypeFlag)),0)+',CYBenefitSummaryTemplate = '+ISNULL(ltrim(str(@CYBenefitSummaryTemplate)),0)+',
				NYBenefitSummaryTemplate = '+ISNULL(ltrim(str(@NYBenefitSummaryTemplate)),0)+',SalaryIllustrationFlag = '+ISNULL(ltrim(str(@SalaryIllustrationFlag)),0)+',
				SignatureTypeFlag = '+ISNULL(ltrim(str(@SignatureTypeFlag)),0)+',CurrentBenefitShowFlag = '+ISNULL(ltrim(str(@CurrentBenefitShowFlag)),0)+',
				AddlDepCustodialDataFlag = '+isnull(ltrim(str(@AddlDepCustodialDataFlag)),0)+',AddlDepEmpInfoDataFlag = '+isnull(ltrim(str(@AddlDepEmpInfoDataFlag)),0)+',
				AddlDepHealthDataFlag = '+isnull(ltrim(str(@AddlDepHealthDataFlag)),0)+',AddlDepMailDataFlag = '+isnull(ltrim(str(@AddlDepMailDataFlag)),0)+',
				AddlDepSchoolDataFlag = '+isnull(ltrim(str(@AddlDepSchoolDataFlag)),0)+',TaxStatusFlag = '+isnull(ltrim(str(@TaxStatusFlag)),0)+',
				AuditLogonID = '+ltrim(@AuditLogonID)+',FlexCreditUsageFlag = '+isnull(ltrim(str(@FlexCreditUsageFlag)),0)+',FlexCreditName = '+ISNULL('"'+ltrim(@FlexCreditName)+'"', @Str1)+',
				FlexUpdateFlag = '+isnull(ltrim(str(@FlexUpdateFlag)),0)+',EarnedCreditsDisplayFlag = 	'+isnull(ltrim(str(@EarnedCreditsDisplayFlag)),0)+',
				AllocatedCreditsDisplayFlag = '+isnull(ltrim(str(@AllocatedCreditsDisplayFlag)),0)+', RemainingCreditsDisplayFlag = '+isnull(ltrim(str(@RemainingCreditsDisplayFlag)),0)+',
				ExcessCreditsFlag = '+isnull(ltrim(str(@ExcessCreditsFlag)),0)+',CYtoNYBenefitFlag = '+isnull(ltrim(str(@CYtoNYBenefitFlag)),0)+',FlexSysProcessFlag = '+isnull(ltrim(str(@FlexSysProcessFlag)),0)+',
				ShowCurrentBenefitOnAEFlag = '+isnull(ltrim(str(@ShowCurrentBenefitOnAEFlag)),0)+', SignOnType = '+isnull(ltrim(str(@SignOnType)), 0)+',
				BICType = '+isnull(ltrim(str(@BICType)),0)+', BICURL = '+ISNULL('"'+ltrim(@BICURL)+'"', @Str1)+',
				EditQLEEffectiveDate = '+IsNull(ltrim(str(@EditQLEEffectiveDate)),0)+',
				ClientPremiumFlag = '+IsNull(ltrim(str(@ClientPremiumFlag)),0)+',
				AllowDependentVerificationFlag = '+IsNull(ltrim(str(@AllowDependentVerificationFlag)),0)+',
				FutureEventsFlag = '+IsNull(ltrim(str(@FutureEventsFlag)),0)+',
				ShowEmployeeID = '+IsNull(ltrim(str(@ShowEmployeeID)),0)+', DependentSSNFlag = '+isnull(ltrim(str(@DependentSSNFlag)),0)+'
				Where EmployersID = '+ltrim(@EmployersID)
	--		print @cmd
				Exec (@cmd)
				If @@Error != 0 OR @@RowCount <= 0
					GOTO RollBackTransaction
				If (@cmd is Null) OR (@cmd = "")
					GOTO RollbackTransaction

				Exec stp_V_EmployerChanges @EmployersID,@Name,@PreviousName,@PreBenShowFlag,@BeneficiaryShowFlag,@PreDepShowFlag,@DependentShowFlag,
					@PreviousDefaultUserPwdFlag,@DefaultUserPwdFlag,@PreviousGEID,@GroupEmployerID,@PreviousGEFlag,@GroupEmployerTypeFlag,@PreGroupCount,@TransactionName,
					@AuditLogonID,@CNFServerInfoID,@EChangeCode Output

				If @EChangeCode = 1
					GOTO RollbackTransaction

				Goto CommitandComplete
			END
		Else
			BEGIN
				Set @ErrorList = '(10005)'
				GOTO ReturnResult
			END

RollBackTransaction:
	If @@Trancount > 0
		ROLLBACK TRANSACTION @TransactionName
	Set @ErrorList = '(10005)'
	GOTO ReturnResult
CommitandComplete:
	If @@Trancount > 0
		COMMIT TRANSACTION @TransactionName
ReturnResult:
	Set XACT_ABORT OFF
	If len(ltrim(@ErrorList))= 0
	Set @cmd = 'Select CNFMessageNumber,CNFMessage from CNF_CopyMessages_SYS Where CNFMessageNumber = -1'
	Else
	Set @cmd = 'Select CNFMessageNumber,CNFMessage from CNF_CopyMessages_SYS Where CNFMessageNumber in '+ltrim(@ErrorList)

	Exec (@cmd)
--		Select @ReturnCode
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON
GO