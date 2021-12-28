SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.stp_S_eeProductTypeList    Script Date: 6/5/2002 2:49:23 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_eeProductTypeList]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_eeProductTypeList]
GO


/****** Object:  Stored Procedure dbo.stp_S_eeProductTypeList    Script Date: 05/01/2002 3:08:17 PM ******/

Create Procedure dbo.stp_S_eeProductTypeList
	@CNFServerInfoID int,
	@EmployersID int = 0

as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/15/2002
	Created By		: Yogesh P
	Description		: This Procedure returns a list of eeProductType

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
Declare @CNFServerInfoID int
Declare @EmployersID int

Set @CNFServerInfoID = 4
--Set @EmployersID = 1
End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)

BEGIN
	SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @EmployersID is NULL OR  @EmployersID = 0
		Set @cmd = 'Select eept.eeProductTypeID,eept.ProductTypeName, HasDependent = 0,HasBeneficiary = 0 from '+ltrim(@CampDBName)+'.dbo.eeProductType eept order by eept.eeProductTypeID'
	Else
		Set @cmd = 'Select eept.eeProductTypeID,eept.ProductTypeName,
				(Select DependentShowFlag from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+') as HasDependent,
				(Select BeneficiaryShowFlag from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+') as HasBeneficiary,
				(Select FlexCreditUsageFlag from '+ltrim(@CampDBName)+'.dbo.Employers Where EmployersID = '+ltrim(@EmployersID)+') as AllowFlexProcessing
						from '+ltrim(@CampDBName)+'.dbo.eeProductType eept order by eept.eeProductTypeID'
--	print @cmd
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

