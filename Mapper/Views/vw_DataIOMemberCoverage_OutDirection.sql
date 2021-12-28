CREATE VIEW [dbo].[vw_DataIOMemberCoverage_InDirection]

AS
SELECT     dbo.DataIOMemberCoverage.PlanID, dbo.DataIOMemberCoverage.mapDirectionFlag, dbo.DataIOMemberCoverage.MemberID, dbo.DataIOMemberCoverage.BenefitID, 
                      dbo.DataIOMemberCoverage.TierID, dbo.DataIOMemberCoverage.CoverageChangeDate, dbo.DataIOMemberCoverage.CoverageCostChangeDate, 
                      dbo.DataIOMemberCoverage.CoverageEndDate, dbo.DataIOMemberCoverage.TerminationDate, dbo.DataIOMemberCoverage.mapJobID, 
                      dbo.carHOVServicesPayrollMapping.HOVImportCode
FROM         dbo.DataIOMemberCoverage LEFT OUTER JOIN
                      dbo.carHOVServicesPayrollMapping ON dbo.DataIOMemberCoverage.PlanID = dbo.carHOVServicesPayrollMapping.BSwiftPlanID
WHERE     (dbo.DataIOMemberCoverage.mapDirectionFlag = 0) AND mapErrorCode IS NULL


