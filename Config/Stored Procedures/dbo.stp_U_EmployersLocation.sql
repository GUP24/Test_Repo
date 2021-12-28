SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

Create Procedure stage.stp_U_EmployersLocation
	@EmployersLocationID int,
	@EmployersID int,
	@Name varchar(50),
	@Address varchar(50),
	@Address2 varchar(50) = NULL,
	@City varchar(40) = NULL,
	@State char(2) = NULL,
	@Zip char(10) =NULL,
	@Country varchar(30) = NULL,
	@Phone char(20) = NULL,
	@Fax varchar(25) = NULL,
	@WebSite varchar(25) = NULL,
	@LocationFlag tinyint = 0,
	@CNFServerInfoID int,
	@EmployerKey varchar(30) = Null,	
	@AuditLogonID int,
	@AdminEmailID varchar(50) = NULL,
	@AdminContactName varchar(50) = NULL,
	@County varchar(50) = NULL,
	@FastAppLocationFlag tinyint = 0,
	@AdminRoleLocAccess varchar(50)=NULL,
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/5/2002
	Created By		: Yogesh P
	Description		: This Procedure Updates an Existing EmployersLocation

	Modification Date	: 8/11/2005
	Modified By		: Yogesh
	Description		: Added the FastAppLocationFlag as part of release 6.6
**/

/** Test Variable Definition
DECLARE	@EmployersLocationID int
DECLARE	@EmployersID int
DECLARE	@Name varchar(50)
DECLARE	@Address varchar(50)
DECLARE	@Address2 varchar(50)
DECLARE	@City varchar(30) 
DECLARE	@State char(2)
DECLARE	@Zip char(10) 
DECLARE	@Country varchar(30)
DECLARE	@Phone char(20) 
DECLARE	@Fax varchar(25) 
DECLARE	@WebSite varchar(25) 
DECLARE	@LocationFlag tinyint 
DECLARE	@CNFServerInfoID int
DECLARE	@EmployerKey varchar(30)
DECLARE	@AuditLogonID int
DECLARE	@LogonID int
DECLARE	@ReturnCode int 
DECLARE	@NewID int 

Set @EmployersLocationID = 6
Set @EmployersID =2
Set @Name = "Local-Configure"
Set @Address = "TEST"
Set @City = "Mountain View"
Set @State = "CA"
Set @Zip = "94043"
Set @LocationFlag = 1
Set @AuditLogonID =2
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2100)
Declare @Str1 varchar(50)
Declare @cmd1 nvarchar(500)
Declare @paramdef nvarchar(100)

Set @Str1 = 'Null'
Set @ReturnCode = 1

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID , @CampDBName output

	If @CampDBName != ""
		BEGIN
		
			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.EmployersLocation
					Set	Name = "'+ltrim(@Name)+'",
						Address  = '+isnull('"'+ltrim(@Address)+'"','"Default Address"')+',
						Address2 = '+isnull('"'+ltrim(@Address2)+'"',@Str1)+',
						City = '+isnull('"'+ltrim(@City)+'"','"Default City"')+',
						State = '+isnull('"'+ltrim(@State)+'"','"XX"')+',
						Zip = '+isnull('"'+ltrim(rtrim(@Zip))+'"','"00000"')+',
						Country = '+isnull('"'+ltrim(@Country)+'"','"USA"')+',
						Phone = '+isnull('"'+ltrim(@Phone)+'"',@Str1)+',
						Fax = '+isnull('"'+ltrim(@Fax)+'"',@Str1)+',
						WebSite = '+isnull('"'+ltrim(@WebSite)+'"',@Str1)+',
						LocationFlag = '+isnull(ltrim(str(@LocationFlag)),0)+',
						AdminEmailID = '+isnull('"'+ltrim(@AdminEmailID)+'"',@Str1)+',
						AdminContactName = '+isnull('"'+ltrim(@AdminContactName)+'"',@Str1)+',
						County = '+isnull('"'+ltrim(@County)+'"',@Str1)+',						
						EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
						AuditLogonID = '+ltrim(@AuditLogonID)+',
						FastAppLocationFlag = '+isnull(ltrim(str(@FastAppLocationFlag)),0)+'						
					Where	EmployersLocationID = '+ltrim(@EmployersLocationID)
			--print @cmd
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
--Select @ReturnCode
END	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
 

