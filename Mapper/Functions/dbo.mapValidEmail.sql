Create Function stage.mapValidEmail (@str VarChar(max))

/******************************************************************
Purpose :   This Proc will return True if the input string is a valid email
			

Inputs  :   @str
		
Returns :   @ValidEmail

Authors	:	Sean Macklin		21-Feb-2018

History:	

Notes:		
*******************************************************************/

Returns bit

Begin
	Declare @Valid bit = 1
	Set @Str = RTrim (@Str)

	Set @Valid = Case
					When @Str Is Null Then 0
					When @Str Not Like '%_@_%._%' Then 0
					When @Str Like '% %' Then 0
					When Not ((Unicode (Right (@Str,1)) >= 65 And Unicode (Right (@Str,1)) <= 90) 
							  or (Unicode (Right (@Str,1)) >= 97 And Unicode (Right (@Str,1)) <= 122)) Then 0
					Else 1
				End

	Return @Valid
End
Go

exec dba.UDFStageToDbo
Go