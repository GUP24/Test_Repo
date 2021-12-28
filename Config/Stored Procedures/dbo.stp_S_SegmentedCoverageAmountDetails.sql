SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/****** Object:  Stored Procedure dbo.stp_S_SegmentedCoverageAmountDetails    Script Date: 6/5/2002 2:49:25 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_S_SegmentedCoverageAmountDetails]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_S_SegmentedCoverageAmountDetails]
GO
/****** Object:  Stored Procedure dbo.stp_S_SegmentedCoverageAmountDetails    Script Date: 05/01/2002 3:08:19 PM ******/
Create Procedure stp_S_SegmentedCoverageAmountDetails
	@SegmentedCoverageAmountID int,
	@EmployersID int,
	@ProductsID int,
	@NYFlag tinyint = 0,
	@CNFServerInfoID int
WITH ENCRYPTION
as
/**
	*********COMMENT INFORMATION*******
	Creation Date 		: 3/20/2002
	Created By		: Yogesh P
	Description		: This Procedure returns the Details of a Segmented Rule

	Modification Date	:
	Modified By		:
	Description		:
**/

/** Test Variable Definition
DECLARE	@SegmentedCoverageAmountID int
DECLARE	@EmployersID int
DECLARE	@ProductsID int
DECLARE	@NYFlag tinyint 
DECLARE	@CNFServerInfoID int

SET @SegmentedCoverageAmountID = 1
Set @EmployersID =2
Set @ProductsID = 108
Set @NYFlag = 0
Set @CNFServerInfoID = 1

End Test Variable Definition **/

Declare @CampDBName varchar(50)
Declare @cmd varchar(1500)
Declare @ProductsTableName varchar(50)
Declare @TableName varchar(50)


BEGIN
SET NOCOUNT ON
	Exec stp_S_CampusDatabaseName @CNFServerInfoID, @CampDBName Output

	If @NYFlag = 0 
		BEGIN
			Set @TableName = 'SegmentedCoverageAmount'
			Set @ProductsTableName = 'Products'
		END
	Else If  @NYFlag = 1
		BEGIN
			Set @TableName = 'NextYearSegmentedCoverageAmount'
			Set @ProductsTableName = 'NextYearProducts'
		END
	Else
		BEGIN
			Set  @TableName = 'SegmentedCoverageAmount'
			Set @ProductsTableName = 'Products'
		END
			
	Set @cmd = 'Select sga.SegmentedCoverageRecordID,sga.SegmentedCoverageAmountID,sga.EmployersID,sga.ProductsID,p.ProductName,sga.SegmentedCoverageName,
				sga.CostAgeCoverageReduceRuleID,arr.AgeReduceRuleName,sga.ProcessOrder,sga.SegmentedCoverageAmount,
				sga.SalaryMultiple,sga.AuditLogonID,sga.EmployerKey,sga.DataChangeDate,
			(Select  CNFFirstName +'' ''+CNFLastName from CNF_UserInfo 
				where CNFUserInfoID  = (Select CNFUserInfoID from CNF_Logon 
				where CNFLogonID = sga.AuditlogonID)) as LastLogonName,
			(Select count(*) from '+ltrim(@CampDBName)+'.dbo.NextYearSegmentedCoverageAmount 
				Where SegmentedCoverageAmountID = sga.SegmentedCoverageAmountID) as NYFlag
			from ('+ltrim(@CampDBName)+'.dbo.'+ltrim(@TableName)+' sga 
			LEFT OUTER JOIN '+ltrim(@CampDBName)+'.dbo.AgeReduceRules arr 
			ON sga.EmployersID = arr.EmployersID and sga.CostAgeCoverageReduceRuleID = arr.AgeReduceRulesID and sga.ProductsID = arr.ProductsID)
			INNER JOIN '+ltrim(@CampDBName)+'.dbo.'+ltrim(@ProductsTableName)+' p ON p.ProductsID = sga.ProductsID
			Where sga.SegmentedCoverageAmountID = '+ltrim(@SegmentedCoverageAmountID)+' and sga.EmployersID = '+ltrim(@EmployersID)+' 
			 and sga.ProductsID = '+ltrim(@ProductsID)+' Order by sga.SegmentedCoverageRecordID,sga.DataChangeDate '
--	print @cmd
	Exec (@cmd)

END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

