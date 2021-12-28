SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

/****** Object:  Stored Procedure dbo.stp_U_EmployersEvents    Script Date: 05/01/2002 3:09:17 PM ******/
Create Procedure stage.stp_U_EmployersEvents
	@eeEventsID int,
	@EmployersID int,
	@EmployersEventName varchar(100),
	@NavigationBarLabel  varchar(50) = NULL,
	@CertificationName varchar(100) = NULL,
	@GracePeriod int,
	@GraceGoneMessage varchar(100) = NULL,
	@ProofRequired tinyint,
	@COBRAFlag tinyint = 0,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@BenDepFlag tinyint = 0,
	@eeIRSEventID int = Null,
	@NumberOfDaysInFuture int = 0,
	@UseGracePeriodRule int = 0,
	@GracePeriodWaitingRuleID int = NULL,
	@ReturnCode int Output
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/21/2002
	Created By			: Yogesh P
	Description			: This procedure updates an existing record in the EmployersEvents table.

	Modification Date	: 6/27/2002
	Modified By			: Yogesh P
	Description			: This procedure is being modified for VER 4.0 The BenDepFlag is now configurable.

	Modification Date	: 1/29/2008
	Modified By			: Subhash
	Description			: JSL Enhancements: Future Event Dates.

	Modification Date	: 1/19/2010
	Modified By			: Subhash
	Description			: CVS/KC's enhancements: Extend grace period
**/

/** Test Variable Definition
DECLARE	@eeEventsID int
DECLARE	@EmployersID int
DECLARE	@EmployersEventName varchar(100)
DECLARE	@NavigationBarLabel  varchar(50)
DECLARE	@CertificationName varchar(100)
DECLARE	@GracePeriod int
DECLARE	@GraceGoneMessage varchar(100)
DECLARE	@ProofRequired tinyint
DECLARE	@COBRAFlag tinyint
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@eeIRSEventID int,
DECLARE	@ReturnCode int

Set @eeEventsID = 8
Set @EmployersID = 2
Set @EmployersEventName = "Tested"
Set @NavigationBarLabel  ="test"
Set @CertificationName = "mi"
Set @GracePeriod =1
Set @GraceGoneMessage = "Bye-Take CARE"
Set @ProofRequired = 0
Set @AuditLogonID = 3333
Set @CNFServerInfoID=  1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @DefNavigationBarLabel varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN

			Set @cmd = 'Select @DefNavigationBarLabel = NavigationBarLabel from ' + ltrim(@CampDBName) + '.dbo.eeEvents Where eeEventsID = ' + ltrim(@eeEventsID)
			Set @cmd1 = N'' + ltrim(@cmd)+''
			Set  @paramdef = N' @DefNavigationBarLabel varchar(50) Output '
			Exec sp_executesql @cmd1, @paramdef,  @DefNavigationBarLabel Output

			Set @cmd = ""
			Set @paramdef = ""
			Set @cmd1 = ""

			If @NavigationBarLabel is NULL
				Set @NavigationBarLabel = @DefNavigationBarLabel

			Set @cmd = 'Update ' + ltrim(@CampDBName) + '.dbo.EmployersEvents
					Set	EmployersEventName = "' + ltrim(@EmployersEventName) + '",
						NavigationBarLabel =' + isnull('"' + ltrim(@NavigationBarLabel) + '"', @Str1) + ',
						CertificationName = ' + isnull('"' + ltrim(@CertificationName) + '"', @Str1) + ',
						GracePeriod = ' + ltrim(@GracePeriod) + ',
						GraceGoneMessage = ' + isnull('"' + ltrim(@GraceGoneMessage) + '"', @Str1) + ',
						ProofRequired = ' + isnull(ltrim(str(@ProofRequired)), 0) + ',
						BenDepFlag = ' + isnull(ltrim(str(@BenDepFlag)), 0) + ',
						COBRAFlag = ' + isnull(ltrim(str(@COBRAFlag)), 0) + ',
						EmployerKey = ' + isnull('"' + ltrim(@EmployerKey) + '"', @Str1) + ',
						AuditLogonID = ' + ltrim(@AuditLogonID) + ',
						eeIRSEventID = ' + isnull('"' + ltrim(@eeIRSEventID) + '"', @Str1) + ',
						NumberOfDaysInFuture = ' + isnull(ltrim(str(@NumberOfDaysInFuture)), 0) + ', 
						UseGracePeriodRule = ' + isnull(ltrim(str(@UseGracePeriodRule)), 0) + ', 
						GracePeriodWaitingRuleID = ' + isnull('"' + ltrim(@GracePeriodWaitingRuleID) + '"', @Str1) + ' 
					Where	EmployersID = ' + ltrim(@EmployersID) + ' and eeEventsID = ' + ltrim(@eeEventsID)
--			print @cmd

			Exec (@cmd)
			If @@Error != 0 OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			GOTO CommitandComplete
		END
	Else
		BEGIN
			Set @ReturnCode = -1
			GOTO ReturnResult
		END

	RollBackTransaction:
		Set @ReturnCode = 1
		Goto ReturnResult
	CommitandComplete:
		Set @ReturnCode = 0
	ReturnResult:
--	sELECT @ReturnCode
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

