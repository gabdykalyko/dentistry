import { api } from '@shared/api/baseApi';
export type Maybe<T> = T | null;
export type InputMaybe<T> = Maybe<T>;
export type Exact<T extends { [key: string]: unknown }> = { [K in keyof T]: T[K] };
export type MakeOptional<T, K extends keyof T> = Omit<T, K> & { [SubKey in K]?: Maybe<T[SubKey]> };
export type MakeMaybe<T, K extends keyof T> = Omit<T, K> & { [SubKey in K]: Maybe<T[SubKey]> };
export type MakeEmpty<T extends { [key: string]: unknown }, K extends keyof T> = { [_ in K]?: never };
export type Incremental<T> = T | { [P in keyof T]?: P extends ' $fragmentName' | '__typename' ? T[P] : never };
/** All built-in and custom scalars, mapped to their actual values */
export type Scalars = {
  ID: { input: string; output: string; }
  String: { input: string; output: string; }
  Boolean: { input: boolean; output: boolean; }
  Int: { input: number; output: number; }
  Float: { input: number; output: number; }
  /** An ISO 8601-encoded datetime */
  ISO8601DateTime: { input: any; output: any; }
};

export type Clinic = {
  __typename?: 'Clinic';
  address: Scalars['String']['output'];
  city: Scalars['String']['output'];
  createdAt: Scalars['ISO8601DateTime']['output'];
  description?: Maybe<Scalars['String']['output']>;
  email: Scalars['String']['output'];
  id: Scalars['ID']['output'];
  name: Scalars['String']['output'];
  phone: Scalars['String']['output'];
  status: Scalars['String']['output'];
  updatedAt: Scalars['ISO8601DateTime']['output'];
};

export type DentistProfile = {
  __typename?: 'DentistProfile';
  bio?: Maybe<Scalars['String']['output']>;
  createdAt: Scalars['ISO8601DateTime']['output'];
  id: Scalars['ID']['output'];
  reviewedAt?: Maybe<Scalars['ISO8601DateTime']['output']>;
  specializations: Array<Specialization>;
  status: Scalars['String']['output'];
  submittedAt?: Maybe<Scalars['ISO8601DateTime']['output']>;
  updatedAt: Scalars['ISO8601DateTime']['output'];
  yearsOfExperience?: Maybe<Scalars['Int']['output']>;
};

export type Mutation = {
  __typename?: 'Mutation';
  /** An example field added by the generator */
  testField: Scalars['String']['output'];
};

export type Query = {
  __typename?: 'Query';
  currentUser?: Maybe<User>;
  specializations: Array<Specialization>;
};

export type Specialization = {
  __typename?: 'Specialization';
  category?: Maybe<Scalars['String']['output']>;
  createdAt: Scalars['ISO8601DateTime']['output'];
  id: Scalars['ID']['output'];
  name: Scalars['String']['output'];
};

export type User = {
  __typename?: 'User';
  createdAt: Scalars['ISO8601DateTime']['output'];
  dentistProfile?: Maybe<DentistProfile>;
  email: Scalars['String']['output'];
  emailVerified: Scalars['Boolean']['output'];
  firstName: Scalars['String']['output'];
  id: Scalars['ID']['output'];
  lastName?: Maybe<Scalars['String']['output']>;
  managedClinics: Array<Clinic>;
  phone: Scalars['String']['output'];
  phoneVerified: Scalars['Boolean']['output'];
  role: Scalars['String']['output'];
  updatedAt: Scalars['ISO8601DateTime']['output'];
};

export type GetSpecializationsQueryVariables = Exact<{ [key: string]: never; }>;


export type GetSpecializationsQuery = { __typename?: 'Query', specializations: Array<{ __typename?: 'Specialization', id: string, name: string, category?: string | null }> };

export type GetCurrentUserQueryVariables = Exact<{ [key: string]: never; }>;


export type GetCurrentUserQuery = { __typename?: 'Query', currentUser?: { __typename?: 'User', id: string, phone: string, email: string, firstName: string, lastName?: string | null, role: string, phoneVerified: boolean, emailVerified: boolean, dentistProfile?: { __typename?: 'DentistProfile', id: string, bio?: string | null, status: string, yearsOfExperience?: number | null, specializations: Array<{ __typename?: 'Specialization', id: string, name: string }> } | null, managedClinics: Array<{ __typename?: 'Clinic', id: string, name: string, city: string, status: string }> } | null };


export const GetSpecializationsDocument = `
    query GetSpecializations {
  specializations {
    id
    name
    category
  }
}
    `;
export const GetCurrentUserDocument = `
    query GetCurrentUser {
  currentUser {
    id
    phone
    email
    firstName
    lastName
    role
    phoneVerified
    emailVerified
    dentistProfile {
      id
      bio
      status
      yearsOfExperience
      specializations {
        id
        name
      }
    }
    managedClinics {
      id
      name
      city
      status
    }
  }
}
    `;

const injectedRtkApi = api.injectEndpoints({
  endpoints: (build) => ({
    GetSpecializations: build.query<GetSpecializationsQuery, GetSpecializationsQueryVariables | void>({
      query: (variables) => ({ document: GetSpecializationsDocument, variables })
    }),
    GetCurrentUser: build.query<GetCurrentUserQuery, GetCurrentUserQueryVariables | void>({
      query: (variables) => ({ document: GetCurrentUserDocument, variables })
    }),
  }),
});

export { injectedRtkApi as api };


