SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON
GO

/****** Object:  Stored Procedure dbo.stp_S_EmployerDetails    Script Date: 05/01/2002 3:08:18 PM ******/
Create Procedure stage.stp_S_EmployerDetails
	@EmployersID int,
	@CNFServerInfoID int

as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/4/2002
	Created By			: Yogesh P
	Description			: This Procedure gets the details of a specific Employer

	Modification Date		: 1/8/2003
	Modified By			: Yogesh P
	Description			: This procedure has been changed for version 5.0 complaince. new columns are added to the table

	Modification Date		: 3/6/2003
	Modified By			: Yogesh P
	Description			: Added TaxStatusFlag to the fields list

	Modification Date		: 3/1/2004
	Modified By			: Yogesh P
	Description			: added 5.5 related changes

	Modification Date		: 3/16/2004
	Modified By			: Subhash
	Description			: Added changes for new filed "ShowCurrentBenefitOnAEFlag" to employers table

	Modification Date		: 1/31/2005
	Modified By			: Carlis
	Description			: This procedure has been changed for version 6.5 complaince. New columns are added to the table

	Modification Date		: 1/16/2008
	Modified By			: Carlis
	Description			: AllowDependentVerificationFlag was added to the table

	Modification Date		: 1/25/2008
	Modified By			: Subhash
	Description			: FutureEventsFlag was added to the table

	Modification Date		: 8/5/2008
	Modified By			: Subhash
	Description			: ShowEmployeeID was added to the table

	Modification Date		: 1/14/2009
	Modified By			: Subhash
	Description			: DependentSSNFlag was added to the table


**/

/** Test Variable Definition
Declare  @EmployersID int
Declare @CNFServerInfoID int
Set @EmployersID = 1
Set @CNFServerInfoID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)

BEGIN
		SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID ,@CampDBName Output

	Set @cmd = 'Select e.EmployersID,e.Name,e.FEDID,e.EmployerKey,e.EmployerURL,e.UniqueKey,
	  	    e.CurrentBenefitFlag,e.BeneficiaryShowFlag,e.DependentShowFlag, e.EncryptPasswordFlag,
		e.DomesticPartnerFlag,e.AddressChangeFlag,e.ShowPremiumCostFlag,e.ReInstatementMaxDays,e.NotReInstatementMaxDays,
		e.HomePageMessage,e.HomePageColor,e.LogonSecurityFlag,e.AuditLogonID,e.DataChangeDate,
	 	e.ConfigID,csi.CNFSetupStartDate,csi.CNFContactFirstName,csi.CNFContactMiddleName,csi.CNFContactLastName,
		csi.CNFContactPhone as CNFContactPhoneNo,csi.CNFContactEmail,
		e.AutomaticDependentCovFlag,e.UserIDPWDChangeFlag,e.ForcedSeqStepFlag,e.AddlDependentDataFlag,
		e.GroupEmployerID,ge.GroupEmployerName,e.FromEmailName,e.FromEmailID,e.SICCode,e.BenefitBankType,
		e.BenefitBankDescription,e.CensusLoadUserFlag,e.DefaultUserPwdFlag,e.GroupEmployerTypeFlag,e.SalaryIllustrationFlag,
		e.TemplateFlag,e.CYBenefitSummaryTemplate,e.NYBenefitSummaryTemplate,e.SignatureTypeFlag,e.CurrentBenefitShowFlag,
		e.AddlDepCustodialDataFlag,e.AddlDepEmpInfoDataFlag,e.AddlDepHealthDataFlag,e.AddlDepMailDataFlag,e.AddlDepSchoolDataFlag,e.TaxStatusFlag,
		e.FlexCreditUsageFlag,e.FlexUpdateFlag,e.FlexCreditName,e.EarnedCreditsDisplayFlag,e.AllocatedCreditsDisplayFlag,e.RemainingCreditsDisplayFlag,
		e.CYtoNYBenefitFlag,e.FlexSysProcessFlag,e.ExcessCreditsFlag,e.ShowCurrentBenefitOnAEFlag, e.SignOnType, 
		e.BICType, e.BICURL, e.EditQLEEffectiveDate, e.ClientPremiumFlag, e.AllowDependentVerificationFlag, e.FutureEventsFlag, e.ShowEmployeeID, 
		e.DependentSSNFlag,
		(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo u INNER JOIN CNF_Logon l
				ON u.CNFUserInfoID = l.CNFUserInfoID and l.CNFLogonID = e.AuditLogonID) as LastLogonName
		    from '+ltrim(@CampDBName)+'.dbo.Employers e
		    INNER JOIN  CNF_ClientSetupInfo csi ON e.ConfigID = csi.CNFClientID
		    INNER JOIN '+ltrim(@CampDBName)+'.dbo.GroupEmployer ge ON e.GroupEmployerID = ge.GroupEmployerID
		Where e.EmployersID = '+ltrim(@EmployersID)
	Exec (@cmd)
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON
GO