SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_U_OEDefaults    Script Date: 6/5/2002 2:49:26 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_U_OEDefaults]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_U_OEDefaults]
GO


/****** Object:  Stored Procedure dbo.stp_U_OEDefaults    Script Date: 05/01/2002 3:09:18 PM ******/

Create Procedure stp_U_OEDefaults
	@ProductsID int,
	@EmployersID int,
	/**@OEDefaultOptionID int = NULL,**/
	/**@OEDefaultCoverageAmount float = NULL,**/
	/**@OEDefaultCoverageID int = NULL,**/
	@OEDefaultLastYearOptionFlag tinyint = 1,
	@EmployerKey varchar(30) = Null,
	@AuditLogonID int,
	@CNFServerInfoID int,
	@CYtoNYEOIRuleFlag tinyint = 0,
	@ReturnCode int Output

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/6/2002
	Created By		: Yogesh P
	Description		: This Procedure updates the OEDefaults table

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@ProductsID int
DECLARE	@EmployersID int
DECLARE	@OEDefaultOptionID int 
DECLARE	@OEDefaultCoverageAmount float 
DECLARE	@OEDefaultCoverageID int 
DECLARE	@OEDefaultLastYearOptionFlag tinyint
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@CYtoNYEOIRuleFlag tinyint
DECLARE	@ReturnCode int 

Set @ProductsID = 16
Set @EmployersID = 1
Set @OEDefaultCoverageAmount = 13
Set @OEDefaultCoverageID = 1
Set @OEDefaultOptionID = 21
Set @OEDefaultLastYearOptionFlag = 1
Set @CYtoNYEOIRuleFlag = 0
Set @AuditLogonID = 3
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(2000)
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

		   /** On 02/12/2003 **/
		   /** Removed all fields that no longer exist in the table **/
			/**If @OEDefaultLastYearOptionFlag = 1
				BEGIN
					Set @OEDefaultOptionID = NULL
					Set @OEDefaultCoverageID = NULL	
				END

			Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.OEDefaults
					Set	OEDefaultOptionID = '+isnull(ltrim(str(@OEDefaultOptionID)),@Str1)+',
						OEDefaultCoverageID = '+isnull(ltrim(str(@OEDefaultCoverageID)),@Str1)+',
						OEDefaultCoverageAmount = '+isnull(ltrim(@OEDefaultCoverageAmount),@Str1)+',
						CYtoNYEOIRuleFlag = '+isnull(ltrim(str(@CYtoNYEOIRuleFlag)),0)+',
						OEDefaultLastYearOptionFlag = '+isnull(ltrim(str(@OEDefaultLastYearOptionFlag)),0)+',
						EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
						AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	ProductsID = '+ltrim(@Productsid)  **/
					
					Set @cmd = 'Update '+ltrim(@CampDBName)+'.dbo.OEDefaults
											Set CYtoNYEOIRuleFlag = '+isnull(ltrim(str(@CYtoNYEOIRuleFlag)),0)+',
											OEDefaultCoverageFlag = '+isnull(ltrim(str(@OEDefaultLastYearOptionFlag)),0)+',
											EmployerKey = '+isnull('"'+ltrim(@EmployerKey)+'"',@Str1)+',				
											AuditLogonID = '+ltrim(@AuditLogonID)+'
					Where	ProductsID = '+ltrim(@Productsid)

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
		GOTO ReturnResult

	ReturnResult:
END	




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

