SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperBeneficiaryCoveragePercentsInfo_Given_PersonsID_ProductsID    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperBeneficiaryCoveragePercentsInfo_Given_PersonsID_ProductsID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperBeneficiaryCoveragePercentsInfo_Given_PersonsID_ProductsID]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperBeneficiaryCoveragePercentsInfo_Given_PersonsID_ProductsID]
							@intMapEmpID	int,
							@intMapJobID	int,
							@intPersonsID	int,
							@intProductsID	int

/******************************************************************
Purpose :   This stored procedure will return Beneficiary Coverage Percents info

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		03/03/2003
			Hung Bui	Modified 	03/14/2003
									5.0
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	
		[DependentsID] 	= CAST(BCP.[CampusDependentsID] AS varchar),
		[PersonsID] 	= CAST(BCP.[CampusPersonsID] AS varchar),
		[ProductsID] 	= CAST(PC.[ProductsID] AS varchar),
		[EmployersID] 	= CAST(PC.[EmployersID] AS varchar),
		[IsPrimary] 	= CAST(BCP.[IsPrimary] AS varchar),
		[Percentage] 	= CAST(BCP.[Percentage] AS varchar),
		[AuditLogonID] 	= '-99'

FROM	AppPersonCoverage50 AS PC
		INNER JOIN Dependents50 AS D
			ON D.[PersonsID] = PC.[PersonsID]
		INNER JOIN BeneficiaryCoveragePercents50 AS BCP
			ON BCP.[PersonsID] = D.[PersonsID]
			AND BCP.[DependentsID] = D.[DependentsID]
WHERE	PC.[mapJobsID] = @intMapJobID
AND		PC.[CampusPersonsID] = CAST(@intPersonsID AS varchar)
AND		PC.[ProductsID] = PC.[ProductsID]
AND		((BCP.[ChangeFlag] IS NULL) OR (BCP.[ChangeFlag] NOT IN ('I', 'U')))
		
		
RETURN






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

