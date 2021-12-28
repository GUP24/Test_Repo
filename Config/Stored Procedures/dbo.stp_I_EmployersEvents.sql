SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

CREATE Procedure stage.stp_I_EmployersEvents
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
	Creation Date 		: 3/20/2002
	Created By			: Yogesh P
	Description			: This procedure inserts a new record in the EmployersEvents table

	Modification Date	: 6/27/2002
	Modified By			: Yogesh P
	Description			: This modification is for Ver 4.0 The BepDep flag is now configurable and will have to be displayed on the screen.

	Modification Date	: 1/29/2008
	Modified By			: Subhash
	Description			: JSL Enhancements: Future Event Dates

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
DECLARE @eeIRSEventID int
DECLARE	@ReturnCode int

Set @eeEventsID = 8
Set @EmployersID = 2
Set @EmployersEventName = "Test"
Set @NavigationBarLabel  ="t"
Set @CertificationName = "m"
Set @GracePeriod =1
Set @GraceGoneMessage = "Bye"
Set @ProofRequired = 0
Set @AuditLogonID = 3333
Set @CNFServerInfoID=  1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)
Declare @ASPPage varchar(100)
Declare @DefNavigationBarLabel varchar(50)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName output

	If @CampDBName ! = ""
		BEGIN

			Set @cmd1 = N'' + 'Select @ASPPage = ASPUrlLink,@DefNavigationBarLabel = NavigationBarLabel from ' + ltrim(@CampDBName) + '.dbo.eeEvents Where eeEventsID = ' + ltrim(@eeEventsID)
			Set  @paramdef = N' @ASPPage varchar(100) Output, @DefNavigationBarLabel varchar(50) Output '
			Exec sp_executesql @cmd1, @paramdef, @ASPPage Output, @DefNavigationBarLabel Output

			Set @paramdef = ""
			Set @cmd1 = ""

			If @NavigationBarLabel is NULL
				Set @NavigationBarLabel = @DefNavigationBarLabel

			Set @cmd = 'Insert into ' + ltrim(@CampDBName) + '.dbo.EmployersEvents
			(eeEventsID,EmployersID,EmployersEventName,BenDepFlag,ASPPage,NavigationBarLabel,
			CertificationName,GracePeriod,GraceGoneMessage,ProofRequired,COBRAFlag, eeIRSEventID, NumberOfDaysInFuture, 
			EmployerKey,AuditLogonID, UseGracePeriodRule, GracePeriodWaitingRuleID)
			Values	(' + ltrim (@eeEventsID) + ',' + ltrim(@EmployersID) + ',"' + ltrim(@EmployersEventName) + '",' + isnull(ltrim(str(@BenDepFlag)),0) + ',
			' + isnull('"' + ltrim(@ASPPage) + '"',@Str1) + ',' + isnull('"' + ltrim(@NavigationBarLabel) + '"',@Str1) + ',' + isnull('"' + ltrim(@CertificationName) + '"',@Str1) + ',
			' + ltrim(@GracePeriod) + ',' + isnull('"' + ltrim(@GraceGoneMessage) + '"',@Str1) + ',' + isnull(ltrim(str(@ProofRequired)),0) + ',
			' + isnull(ltrim(str(@COBRAFlag)),0) + ', ' + isnull('"' + ltrim(@eeIRSEventID) + '"', @Str1) + ', ' + isnull(ltrim(str(@NumberOfDaysInFuture)),0) + ', 
			' + isnull('"' + ltrim(@EmployerKey) + '"',@Str1) + ',' + ltrim(@AuditLogonID) + ','+ltrim(@UseGracePeriodRule)+ ', ' + isnull('"' + ltrim(@GracePeriodWaitingRuleID) + '"',@Str1) + ' )'

			--print @cmd
			Exec (@cmd)
			If @@Error != 0  OR @@RowCount <= 0
				GOTO RollbackTransaction
			If (@cmd is Null) OR (@cmd = "")
				GOTO RollbackTransaction

			Goto CommitandComplete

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
	GOTO ReturnResult
ReturnResult:
--	Select  @ReturnCode
END
GO
SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS ON
GO

