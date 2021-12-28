SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_M_DependencyProducts    Script Date: 6/5/2002 2:49:21 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_M_DependencyProducts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_M_DependencyProducts]
GO
/****** Object:  Stored Procedure dbo.stp_M_DependencyProducts    Script Date: 05/01/2002 3:10:10 PM ******/
CREATE Procedure stp_M_DependencyProducts
		@DePProductsID int = Null,
		@EmployersID int,
		@PrimaryProductID int  = Null,
		@DependencyProductID int = Null,
		@PrimaryOptionsID int = Null,
		@DependencyOptionsID int = Null,
		@DependencyPercentage int = Null,
		@EmployerKey varchar(30) = Null,
		@AuditLogonID int,
		@CNFServerInfoID int,
		@NYFlag tinyint = 0,
		@ReturnCode int Output,
		@NewID int Output
WITH ENCRYPTION
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 4/1/2002
	Created By		: Yogesh P
	Description		: This Procedure modifies the DependencyProduct data.

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@DePProductsID int 
DECLARE	@EmployersID int
DECLARE	@PrimaryProductID int
DECLARE	@DependencyProductID int 
DECLARE	@PrimaryOptionsID int 
DECLARE	@DependencyOptionsID int 
DECLARE	@DependencyPercentage int
DECLARE	@EmployerKey varchar(30) 
DECLARE	@AuditLogonID int
DECLARE	@CNFServerInfoID int
DECLARE	@NYFlag tinyint
DECLARE	@ReturnCode int 
DECLARE	@NewID int

Set @DepProductsID = 4
Set @EmployersID = 2
Set @PrimaryProductID = 118
Set @DependencyProductID = 118
Set @PrimaryOptionsID = 261
Set @DependencyOptionsID = 259
Set @DependencyPercentage = 4.89
Set @AuditLogonID = 3333
Set @CNFServerInfoID = 1
Set @NYFlag = 2

End Test Variable Definition **/

--Declare @CampDBName varchar(50)-
--Declare @cmd varchar(500)

BEGIN
	
--	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @DepProductsID is NULL
		Exec stp_I_DependencyProducts 	@DePProductsID,@EmployersID,@PrimaryProductID,
							@DependencyProductID,@PrimaryOptionsID,
							@DependencyOptionsID,@DependencyPercentage,
							@EmployerKey,@AuditLogonID,@CNFServerInfoID,
							@NYFlag,@ReturnCode Output,@NewID Output
	Else
		BEGIN
			Exec stp_U_DependencyProducts	@DePProductsID,@EmployersID,@PrimaryProductID,
								@DependencyProductID,@PrimaryOptionsID,
								@DependencyOptionsID,@DependencyPercentage,
								@EmployerKey,@AuditLogonID,@CNFServerInfoID,
								@NYFlag,@ReturnCode Output
			Set @NewID = -1
		END
--	Select @NewID
--	Select @ReturnCode
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

